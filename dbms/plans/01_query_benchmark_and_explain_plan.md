# Plan 01: Query Benchmark & `EXPLAIN ANALYZE` Execution Plan

This plan operationalizes [05_query_timings.md](../05_query_timings.md) against [03_schema.sql](../03_schema.sql) and [04_queries.sql](../04_queries.sql) so every timing and query plan recorded for the demo comes from a single, reproducible PostgreSQL data set.

---

## 1. Environment & Pre-flight Checklist

| Step | Action | Verification |
| --- | --- | --- |
| 1 | Verify PostgreSQL 16+ is running locally | `psql --version` reports 16.x or newer |
| 2 | Create clean database `buzzbox` | `createdb buzzbox` exits 0 |
| 3 | Enable `pgcrypto` (required by `05_query_timings.md` for `gen_random_uuid()`) | `psql -d buzzbox -c 'CREATE EXTENSION IF NOT EXISTS pgcrypto;'` |
| 4 | Load schema DDL | `psql -d buzzbox -f 03_schema.sql` completes with `COMMIT` |
| 5 | Load representative seed data & update planner stats | `psql -d buzzbox -f plans/seed_and_explain.sql` (includes `ANALYZE;`) |

> **Important:** PostgreSQL (`psql` / `postgres`) must be available on the host machine when executing these steps. Do not record estimated or placeholder execution times into `05_query_timings.md`.

---

## 2. Representative Data Sizing Plan

To ensure `EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)` exercises joins, aggregations, filters, and indexes meaningfully (rather than collapsing every table into a 1-page sequential scan):

| Table | Minimum Demo Seed | Recommended Benchmark Scale | Purpose |
| --- | --- | --- | --- |
| `User` | 15–25 rows | 1,000+ rows | Mix of `'user'`, `'organizer'`, `'admin'` roles |
| `Organizer` | 3–5 rows | 25+ rows | Multi-event vs single-event organizers (Query 9) |
| `Category` | 5–8 rows | 10–15 rows | Multiple tags per event for `STRING_AGG(DISTINCT ...)` (Query 1) |
| `Venue` | 4–6 rows | 20+ rows | Varying `capacity` values (Query 5) |
| `Event` | 8–10 rows | 100+ rows | Mix of `'upcoming'`, `'ongoing'`, `'completed'`, `'cancelled'`; include upcoming events with zero confirmed bookings (Query 10) and events without a venue (`venueId IS NULL`) |
| `TicketType` | 20–30 rows | 300+ rows | Include active sale windows (`saleStart`/`saleEnd`), expired sales, sold-out tiers (`availableQuantity = 0`), and low-inventory tiers (`<= 20%` remaining for Query 6) |
| `Booking` | 20–40 rows | 2,000+ rows | Mix of `'confirmed'`, `'pending'`, `'cancelled'` |
| `BookingItem` | 30–60 rows | 3,500+ rows | Multi-tier bookings to test `STRING_AGG` in Query 3 |
| `Payment` | 25–45 rows | 2,500+ rows | Mix of `'successful'`, `'pending'`, `'failed'`, `'refunded'` (tests retry attempts & Query 4/7 filtering) |
| `Ticket` | 50–100 rows | 5,000+ rows | Mix of `'valid'`, `'used'`, `'cancelled'` |
| `CheckIn` | 15–30 rows | 1,500+ rows | Subset of `'used'` tickets checked in by `'admin'`/`'organizer'` users (Queries 5 & 8) |

Always run `ANALYZE;` after inserting or modifying bulk data so `pg_statistic` reflects actual row counts and selectivity.

---

## 3. Bind Parameter Plan

`04_queries.sql` uses named parameters that must be bound to concrete rows from the loaded data set before running `EXPLAIN`:

| Query | Parameter | Source in Seed Data |
| --- | --- | --- |
| Query 2 (optional filter) | `:event_id` | An `'upcoming'` event with active `TicketType` rows |
| Query 3 | `:user_id` | A customer `"User"."id"` who has multiple bookings and mixed payment statuses |
| Query 8 | `:qr_code` | A `"Ticket"."qrCode"` UUID (test both an eligible `'valid'` ticket on a `'confirmed'` booking and an already checked-in ticket) |

---

## 4. Per-Query Expected Access Paths & Plan Inspection Guide

When inspecting the saved `EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)` output for each query in `04_queries.sql`, verify the following planner behaviors against `03_schema.sql`:

1. **Query 1 — Browse upcoming events**
   - **Filters:** `e."status" = 'upcoming' AND e."startDate" > CURRENT_TIMESTAMP`
   - **Expected index use:** `Event_startDate_idx` (range scan on `startDate > CURRENT_TIMESTAMP` with filter on `status`) or Seq Scan on small data sets; PK lookups on `Organizer` and `Venue`; `TicketType_eventId_idx` and `EventCategory` PK index for joins.
   - **Watch for:** Row multiplication across `EventCategory` × `TicketType` before `GROUP BY`; `STRING_AGG(DISTINCT c."name", ...)` requires an internal sort per group.

2. **Query 2 — List currently saleable ticket types**
   - **Filters:** `e."status" = 'upcoming'`, `saleStart`/`saleEnd` window, `tt."availableQuantity" > 0`
   - **Expected index use:** `TicketType_eventId_idx` or Hash Join between `Event` and `TicketType`, followed by Sort on `(e."startDate", tt."price")`. With the optional `AND tt."eventId" = :event_id`, expect `Index Scan using "TicketType_eventId_idx"`.

3. **Query 3 — Customer booking history and payment state**
   - **Filters:** `b."userId" = :user_id`
   - **Expected index use:** `Booking_userId_idx` for `"Booking"`.
   - **Watch for:** Both CTEs (`booking_tickets` and `booking_payments`) aggregate the entire `BookingItem` and `Payment` tables because they are unparameterized and grouped by `bookingId`. At larger scales, check whether the planner hashes all bookings before joining, or whether pushing `WHERE "bookingId" IN (SELECT "id" FROM "Booking" WHERE "userId" = :user_id)` improves latency.

4. **Query 4 — Event sales report**
   - **Filters:** `p."status" = 'successful'` (in `successful_payments`), `b."status" = 'confirmed'`
   - **Expected index use:** Hash Aggregates across `Payment`, `Booking`, and `BookingItem` joined to `Event`; `Payment_bookingId_idx` and `Booking_eventId_idx` support nested-loop/merge paths when selective.
   - **Watch for:** `successful_payments` joins `Booking` on `bookingId`, and `confirmed_ticket_counts` scans `BookingItem` separately; verify `Buffers: shared hit/read` remains bounded.

5. **Query 5 — Venue capacity vs confirmed tickets & check-ins**
   - **Expected index use:** `Booking` -> `BookingItem` -> `Ticket` (`Ticket_bookingItemId_idx`) -> `CheckIn` (`CheckIn_ticketId_key` unique index) and join to `Event` / `Venue`.
   - **Note:** `JOIN "Venue"` intentionally omits events where `venueId IS NULL`.

6. **Query 6 — Low-inventory ticket types (`<= 20%` left)**
   - **Filters:** `e."status" IN ('upcoming', 'ongoing')`, `tt."availableQuantity" <= tt."totalQuantity" * 0.20`
   - **Expected index use:** `TicketType_eventId_idx` / Hash Join with `Event`. Because `availableQuantity <= totalQuantity * 0.20` compares two columns, a standard single-column index on `availableQuantity` cannot directly satisfy it without a partial or expression index.

7. **Query 7 — Top 10 highest-spending customers**
   - **Filters:** `b."status" = 'confirmed' AND p."status" = 'successful'`, `LIMIT 10`
   - **Expected index use:** `Booking_userId_idx` / `Payment_bookingId_idx` or Hash Join + Hash Aggregate + `Sort (top-N heapsort)` for `LIMIT 10`.

8. **Query 8 — QR-ticket validation**
   - **Filter:** `t."qrCode" = :qr_code::UUID`
   - **Expected index use:** `Index Scan` on the unique index created by `"Ticket"."qrCode" UNIQUE`, followed by PK lookups on `BookingItem`, `Booking`, `Event`, `User`, and unique index lookup on `"CheckIn"("ticketId")`.
   - **Expectation:** Fastest query in the suite (single-row lookup, typically sub-millisecond on warmed cache).

9. **Query 9 — Organizer performance**
   - **Expected index use:** `Event_organizerId_idx`, `Booking_eventId_idx`, `Payment_bookingId_idx` (or Hash Joins across full tables for small/medium catalogs).

10. **Query 10 — Upcoming events without confirmed bookings**
    - **Filters:** `e."status" = 'upcoming' AND NOT EXISTS (...)`
    - **Expected index use:** Hash Anti Join or Nested Loop Anti Join using `Booking_eventId_idx` on `"Booking"(eventId)` with filter `status = 'confirmed'`.

---

## 5. Timing Collection Protocol (3-Run Rule)

For each query (1 through 10):

1. Run the query prefixed with `EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)` **three consecutive times** in the same `psql` session.
2. Record **Run 1** in the `Run 1 (warm-up)` column of `05_query_timings.md` (discard from the average because shared buffers / OS page cache may be cold).
3. Record `Execution Time` (not `Planning Time`) from **Run 2** and **Run 3**.
4. Compute `Average (ms) = (Run 2 + Run 3) / 2` to 3 decimal places.
5. Save the full text output of Run 3 for each query (e.g., `plans/q01_explain.txt` through `plans/q10_explain.txt`) if plan trees are requested during review.
