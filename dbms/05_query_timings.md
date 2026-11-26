# Query Performance and Timings

## Test environment

| Item | Value |
| --- | --- |
| DBMS | PostgreSQL 16+ |
| Schema | `03_schema.sql` |
| Queries tested | `04_queries.sql` (Queries 1–10) |
| Timing command | `EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)` |
| Measurement used | PostgreSQL's `Execution Time` value (milliseconds) |

The schema requires the `pgcrypto` extension because `Ticket.qrCode` uses
`gen_random_uuid()`. Run this once before loading the schema:

```sql
CREATE EXTENSION IF NOT EXISTS pgcrypto;
```

## Benchmark procedure

Timings must be collected against the same database and data set used for the
demonstration. This keeps the report reproducible and avoids reporting made-up
numbers. Load the schema, insert representative test data, then run each query
three times. Discard the first run (it may populate PostgreSQL's cache) and
record the average of runs 2 and 3.

```bash
createdb buzzbox
psql -d buzzbox -c 'CREATE EXTENSION IF NOT EXISTS pgcrypto;'
psql -d buzzbox -f dbms/03_schema.sql
psql -d buzzbox
```

Inside `psql`, replace each named value such as `:user_id` or `:qr_code` with a
real value from the test data, then prefix the query with:

```sql
EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
```

At the end of the plan, PostgreSQL prints a line similar to:

```text
Execution Time: 1.284 ms
```

Record that value. `Planning Time` is deliberately not used below because it
measures query compilation, not the work needed to return the result.

## Query-by-query performance notes

| Query | Purpose | Main access path / supporting index | Timing to record |
| --- | --- | --- | --- |
| 1 | Browse upcoming events | `Event_startDate_idx`; joins on primary keys | Average `Execution Time` (ms) |
| 2 | List saleable ticket types | `TicketType_eventId_idx` plus `Event` primary key | Average `Execution Time` (ms) |
| 3 | Customer booking history | `Booking_userId_idx`, `Payment_bookingId_idx`; `BookingItem` is aggregated by booking | Average `Execution Time` (ms) |
| 4 | Event sales report | `Booking_eventId_idx`, `Payment_bookingId_idx` | Average `Execution Time` (ms) |
| 5 | Capacity and check-in report | `Booking_eventId_idx`, `Ticket_bookingItemId_idx`; primary-key joins | Average `Execution Time` (ms) |
| 6 | Low-inventory ticket types | `TicketType_eventId_idx`; filter on quantities | Average `Execution Time` (ms) |
| 7 | Highest-spending customers | `Booking_userId_idx`, `Payment_bookingId_idx` | Average `Execution Time` (ms) |
| 8 | QR-ticket validation | unique index created by `Ticket.qrCode UNIQUE` | Average `Execution Time` (ms) |
| 9 | Organizer performance | `Event_organizerId_idx`, `Booking_eventId_idx`, `Payment_bookingId_idx` | Average `Execution Time` (ms) |
| 10 | Events without confirmed bookings | `Booking_eventId_idx` supports the correlated `NOT EXISTS` check | Average `Execution Time` (ms) |

## Result sheet

Fill this table from the `EXPLAIN ANALYZE` output immediately before the final
demo. A single, consistent test data set must be used for every row.

| Query | Run 1 (warm-up) | Run 2 (ms) | Run 3 (ms) | Average (ms) | Notes |
| --- | ---: | ---: | ---: | ---: | --- |
| 1. Browse upcoming events |  |  |  |  |  |
| 2. Saleable ticket types |  |  |  |  |  |
| 3. Booking history |  |  |  |  |  |
| 4. Event sales report |  |  |  |  |  |
| 5. Capacity / check-ins |  |  |  |  |  |
| 6. Low-inventory tickets |  |  |  |  |  |
| 7. Top customers |  |  |  |  |  |
| 8. QR-ticket validation |  |  |  |  |  |
| 9. Organizer performance |  |  |  |  |  |
| 10. Events without bookings |  |  |  |  |  |

## Interpretation

Query 8 should normally be the fastest lookup because it searches the unique
`Ticket.qrCode` index for one ticket. Queries 4, 5, 7, and 9 are aggregate
reports over multiple tables, so their execution time will grow with the number
of bookings, payments, and tickets. The indexes defined in `03_schema.sql`
cover the common foreign-key joins and the most frequent filters.

For a realistic result, use enough data to exercise the joins (for example,
multiple organizers, events, ticket types, bookings, payments, and check-ins).
After bulk inserts, run `ANALYZE;` before testing so PostgreSQL has current
table statistics and can choose an appropriate query plan.
