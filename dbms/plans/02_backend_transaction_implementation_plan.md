# Plan 02: Backend Transaction & Concurrency Implementation Plan

`04_queries.sql` covers the **read-only** application and reporting queries. To keep the database consistent and prevent overselling, duplicate check-ins, or stale payment state, the application write layer must implement the following transactional workflows against [03_schema.sql](../03_schema.sql).

---

## 1. Workflow A — Create Booking & Reserve Inventory

### Goal
Create a `'pending'` `"Booking"` and its `"BookingItem"` rows while atomically decrementing `"TicketType"."availableQuantity"` without race conditions or negative stock.

### Transaction Design (`READ COMMITTED` with row-level locks or conditional update)
1. **Lock & validate ticket types in deterministic order** (`ORDER BY "id"` to prevent deadlocks on multi-tier purchases):
   - Verify the target `"Event"."status" = 'upcoming'` (or `'ongoing'` if walk-up sales are allowed).
   - For each requested `(ticketTypeId, quantity)`:
     - Verify `saleStart IS NULL OR saleStart <= CURRENT_TIMESTAMP`.
     - Verify `saleEnd IS NULL OR saleEnd >= CURRENT_TIMESTAMP`.
     - Atomically reserve inventory:
       ```sql
       UPDATE "TicketType"
       SET "availableQuantity" = "availableQuantity" - :qty
       WHERE "id" = :ticket_type_id
         AND "eventId" = :event_id
         AND ("saleStart" IS NULL OR "saleStart" <= CURRENT_TIMESTAMP)
         AND ("saleEnd" IS NULL OR "saleEnd" >= CURRENT_TIMESTAMP)
         AND "availableQuantity" >= :qty
       RETURNING "price";
       ```
     - If 0 rows are returned, `ROLLBACK` the transaction and return `409 Conflict` (insufficient inventory or outside sale window).
2. **Compute `totalAmount` server-side** from the returned `"TicketType"."price"` values (never trust client-supplied prices).
3. **Insert `"Booking"`** with `status = 'pending'` and a unique `bookingCode` (e.g., `BB-YYYYMMDD-XXXXXX`), then insert `"BookingItem"` rows storing the unit `"price"` snapshot at booking time.
4. `COMMIT`.

### Venue Capacity Guard (Optional Business Rule)
Notice Query 5 compares `"Venue"."capacity"` against confirmed tickets. If an event has multiple `"TicketType"` rows whose sum of `"totalQuantity"` could exceed `"Venue"."capacity"`, enforce `SUM("totalQuantity") <= venue.capacity` in the organizer's event/ticket-type creation endpoint.

---

## 2. Workflow B — Payment Recording, Confirmation & Ticket Issuance

### Goal
Transition a `'pending'` `"Booking"` to `'confirmed'` when a `'successful'` `"Payment"` is recorded, and issue individual `"Ticket"` rows matching `"BookingItem"."quantity"`.

### Transaction Design
1. **Idempotency check on `transactionId`:**
   - `"Payment"."transactionId"` is `UNIQUE`. Use `INSERT ... ON CONFLICT ("transactionId") DO NOTHING` or handle unique-violation (`23505`) so duplicate payment gateway webhooks do not double-confirm or double-issue tickets.
2. **Lock booking row:**
   - `SELECT "status", "totalAmount" FROM "Booking" WHERE "id" = :booking_id FOR UPDATE;`
   - Reject if `"Booking"."status" = 'cancelled'`.
3. **Record `"Payment"`**:
   - Validate payment `amount` matches `"Booking"."totalAmount"` before setting `status = 'successful'`.
   - If `status = 'failed'`, store the `"Payment"` row (`failed`) and leave `"Booking"."status"` as `'pending'` (or expire/cancel after timeout).
4. **Confirm booking & generate tickets** (when `Payment.status = 'successful'` and `Booking.status = 'pending'`):
   - Update `"Booking" SET "status" = 'confirmed' WHERE "id" = :booking_id`.
   - For each `"BookingItem"` of the booking, insert `"quantity"` rows into `"Ticket"` using `generate_series(1, bi."quantity")` so `qrCode` (`UUID DEFAULT gen_random_uuid()`) and unique `ticketCode` are generated atomically inside PostgreSQL.
5. `COMMIT`.

---

## 3. Workflow C — Booking Expiration, Cancellation & Refunds

### Goal
Release reserved `"TicketType"."availableQuantity"` when a `'pending'` booking expires or a `'confirmed'` booking is cancelled/refunded.

### Steps
1. **Pending booking timeout job** (e.g., bookings still `'pending'` after 15 minutes):
   - `SELECT "id" FROM "Booking" WHERE "status" = 'pending' AND "bookingDate" < CURRENT_TIMESTAMP - INTERVAL '15 minutes' FOR UPDATE SKIP LOCKED;`
   - Update `"Booking"."status"` to `'cancelled'` and restore `"TicketType"."availableQuantity"` by the sum of `"BookingItem"."quantity"` per `ticketTypeId`.
2. **Confirmed booking cancellation / refund**:
   - Lock `"Booking"` `FOR UPDATE`.
   - Update `"Booking"."status" = 'cancelled'`.
   - Update `"Ticket"."status" = 'cancelled'` for all tickets belonging to that booking's `BookingItem`s (so Query 8 rejects them at the gate).
   - Update `"Payment"."status" = 'refunded'` (or insert a refund record depending on gateway policy).
   - Restore `"TicketType"."availableQuantity"` only if the event has not yet completed/passed.

> **Important alignment with Query 4 & Query 7:** Queries 4 and 7 require **both** `b."status" = 'confirmed'` and `p."status" = 'successful'`. Updating both on refund/cancellation ensures refunded orders are immediately excluded from revenue and top-customer totals.

---

## 4. Workflow D — Gate QR Validation & Check-In

### Goal
Match Query 8's validation rules in `04_queries.sql` and guarantee each ticket can only be checked in once.

### Transaction Design
1. **Run Query 8 logic with row lock:**
   - Look up `"Ticket"` by `"qrCode" = :qr_code::UUID` (`FOR UPDATE OF t`).
   - Evaluate the exact rules from Query 8:
     - `b."status" <> 'confirmed'` → reject (`invalid booking`)
     - `t."status" <> 'valid'` → reject (`ticket is not valid`)
     - `ci."id" IS NOT NULL` → reject (`already checked in`)
     - `e."status" = 'cancelled'` → reject (`event cancelled`)
   - Optionally check event time window (`e."status" IN ('upcoming', 'ongoing')`).
2. **Record check-in atomically:**
   - Insert into `"CheckIn" ("ticketId", "checkedInBy")` (protected by `UNIQUE ("ticketId")`).
   - Update `"Ticket" SET "status" = 'used' WHERE "id" = :ticket_id`.
3. `COMMIT`.

---

## 5. Error Handling & Audit Expectations

| Scenario | PostgreSQL Signal / Constraint | Application Response |
| --- | --- | --- |
| Duplicate email on signup | `23505` on `"User"."email"` | `409 Conflict` |
| Duplicate payment webhook | `23505` on `"Payment"."transactionId"` | `200 OK` (idempotent no-op) |
| Simultaneous QR scan at two gates | `23505` on `"CheckIn"."ticketId"` or `t.status <> 'valid'` after lock | `409 Conflict` (`already checked in`) |
| Oversell attempt | `UPDATE` affects 0 rows (or `23514` on `availableQuantity >= 0`) | `409 Conflict` (`sold out`) |
| Invalid `endDate <= startDate` | `23514` (`CHECK ("endDate" > "startDate")`) | `400 Bad Request` |
