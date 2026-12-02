# Plan 03: Schema Alignment, Indexing & Constraint Hardening Plan

This plan catalogs concrete inconsistencies, indexing gaps, and constraint improvements observed across [01_normalization.md](../01_normalization.md), [02_er_diagram.png](../02_er_diagram.png), [03_schema.sql](../03_schema.sql), and [04_queries.sql](../04_queries.sql).

---

## 1. Documentation & Schema Alignment

### Finding
- `02_er_diagram.png`, `03_schema.sql`, `04_queries.sql`, and `05_query_timings.md` all model the **BuzzBox Event Ticket Booking System** (`User`, `Organizer`, `Category`, `Venue`, `Event`, `EventCategory`, `TicketType`, `Booking`, `BookingItem`, `Payment`, `Ticket`, `CheckIn`).
- `01_normalization.md` currently walks through a **campus feed** example (`Programs`, `Members`, `Posts`, `PostReactions`, `Comments`, `Tags`, `PostTags`) with a note that the app schema was not in the repository at the time it was written.

### Action Plan
1. Keep or archive the campus-feed example only if required as a generic exercise; otherwise, rewrite `01_normalization.md` to trace 1NF → 2NF → 3NF directly on BuzzBox's Event Ticket Booking domain (e.g., splitting a flat order/event sheet into `User`, `Organizer`, `Venue`, `Event`, `Category`, `EventCategory`, `TicketType`, `Booking`, `BookingItem`, `Payment`, `Ticket`, and `CheckIn`).
2. Verify all 12 tables and cardinalities in `02_er_diagram.png` remain synchronized with any DDL changes made to `03_schema.sql`.

---

## 2. Foreign-Key & Composite Index Plan

`03_schema.sql` currently defines 7 explicit indexes:
- `Event_organizerId_idx`
- `Event_startDate_idx`
- `Booking_userId_idx`
- `Booking_eventId_idx`
- `TicketType_eventId_idx`
- `Payment_bookingId_idx`
- `Ticket_bookingItemId_idx`

PostgreSQL creates implicit indexes for `PRIMARY KEY` and `UNIQUE` constraints (`User.email`, `Category.name`, `Booking.bookingCode`, `Payment.transactionId`, `Ticket.ticketCode`, `Ticket.qrCode`, `CheckIn.ticketId`), **not** for foreign keys.

### Phase A — Missing Foreign-Key Indexes (Prevent sequential scans on joins and `ON DELETE` cascades)

| Proposed Index | Column(s) | Supported Operations |
| --- | --- | --- |
| `Organizer_userId_idx` | `"Organizer" ("userId")` | Deleting a `"User"` (`ON DELETE CASCADE`), looking up organizer profiles by user |
| `Event_venueId_idx` | `"Event" ("venueId")` | Joining `"Venue"` in Queries 1 & 5, filtering events by venue |
| `EventCategory_categoryId_idx` | `"EventCategory" ("categoryId")` | PK is `("eventId", "categoryId")`; reverse lookups by `categoryId` or `ON DELETE CASCADE` on `"Category"` |
| `BookingItem_bookingId_idx` | `"BookingItem" ("bookingId")` | Queries 3, 4, 5, 8 and `ON DELETE CASCADE` from `"Booking"` |
| `BookingItem_ticketTypeId_idx` | `"BookingItem" ("ticketTypeId")` | Query 3 join to `"TicketType"`, checking ticket-type sales |
| `CheckIn_checkedInBy_idx` | `"CheckIn" ("checkedInBy")` | Auditing check-ins per staff user |

### Phase B — Query-Driven Composite / Partial Indexes (for `04_queries.sql` at scale)

| Proposed Index | Definition | Target Query |
| --- | --- | --- |
| `Event_status_startDate_idx` | `ON "Event" ("status", "startDate")` | Queries 1, 2, 10 (`e."status" = 'upcoming' ORDER BY e."startDate"`) |
| `Booking_eventId_status_idx` | `ON "Booking" ("eventId", "status")` | Queries 4, 5, 9, 10 (`WHERE b."eventId" = ... AND b."status" = 'confirmed'`) |
| `Booking_userId_bookingDate_idx` | `ON "Booking" ("userId", "bookingDate" DESC)` | Query 3 (avoids sorting per user's booking history) |
| `Payment_bookingId_status_idx` | `ON "Payment" ("bookingId", "status")` | Queries 3, 4, 7, 9 (`p."status" = 'successful'`) |

> **Benchmark discipline:** Capture baseline timings in `05_query_timings.md` using `03_schema.sql` *before* adding Phase A/B indexes, then optionally document before/after timings in a second run.

---

## 3. Data-Integrity Constraint Hardening Plan

Inspecting `03_schema.sql` reveals several business invariants that are currently enforced only by convention:

| Table | Proposed Constraint / Rule | Reason |
| --- | --- | --- |
| `"TicketType"` | `CHECK ("availableQuantity" <= "totalQuantity")` | Prevents restock/refund bugs from pushing available seats above total allocation |
| `"TicketType"` | `CHECK ("saleEnd" IS NULL OR "saleStart" IS NULL OR "saleEnd" > "saleStart")` | Mirrors `"Event"`'s `CHECK ("endDate" > "startDate")` |
| `"BookingItem"` | `UNIQUE ("bookingId", "ticketTypeId")` (if one line per tier per booking) | Simplifies reservation updates and prevents fragmented line items |
| `"Organizer"` | `UNIQUE ("userId")` (if 1:1 user-to-organizer account) | Clarifies whether one user can manage multiple organizer entities (`1:N` in current ER diagram) |
| `"Event"`, `"Booking"`, `"Payment"`, `"Ticket"`, `"CheckIn"` | Review `ON DELETE` clauses (explicit `ON DELETE RESTRICT` vs `SET NULL` on `"CheckIn"."checkedInBy"`) | Makes deletion behavior explicit (`SET NULL` on `"CheckIn"."checkedInBy"` prevents a staff deletion from blocking or failing if a user is ever removed) |

---

## 4. Query Refinement Opportunities in `04_queries.sql`

- **Query 3 (`booking_tickets` and `booking_payments` CTEs):** Currently aggregate across *all* `"BookingItem"` and `"Payment"` rows before joining to `WHERE b."userId" = :user_id`. Filtering `"Booking"` first in a `user_bookings` CTE (or pushing `b."userId" = :user_id` into lateral subqueries / filtered CTEs) avoids full-table aggregation when the user base grows.
- **Query 3 (`booking_payments`):** `MAX(p."status")` uses lexicographical ordering (`'successful' > 'refunded' > 'pending' > 'failed'`) when no `'successful'` payment exists. Replace with an explicit priority (`CASE` or `ORDER BY p."paymentDate" DESC LIMIT 1` in `LATERAL`) so `'pending'` vs `'failed'` vs `'refunded'` reflects the latest attempt rather than alphabetical order.
- **Query 4 & Query 9 (`SUM(p."amount")`):** If a booking ever had partial/split successful payments or a partially refunded payment, ensure application rules allow at most one `'successful'` payment per confirmed booking (e.g., partial unique index `CREATE UNIQUE INDEX "Payment_one_successful_per_booking_uidx" ON "Payment" ("bookingId") WHERE "status" = 'successful';`) so revenue cannot be double-counted.
