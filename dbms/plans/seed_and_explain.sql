-- =====================================================================
-- BuzzBox - Reproducible Seed Data & EXPLAIN ANALYZE Runner
-- Target: PostgreSQL 16+ (after running 03_schema.sql)
--
-- Usage:
--   createdb buzzbox
--   psql -d buzzbox -c 'CREATE EXTENSION IF NOT EXISTS pgcrypto;'
--   psql -d buzzbox -f 03_schema.sql
--   psql -d buzzbox -f plans/seed_and_explain.sql
--
-- Note: Running this script inserts representative test data (only when
-- "User" is empty) and runs EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
-- three times per query (1 warm-up + 2 timed runs) as specified in
-- 05_query_timings.md.
-- =====================================================================

\set ON_ERROR_STOP on

DO $$
DECLARE
    v_user_alice   BIGINT;
    v_user_bob     BIGINT;
    v_user_carol   BIGINT;
    v_user_dave    BIGINT;
    v_user_org1    BIGINT;
    v_user_org2    BIGINT;
    v_user_staff   BIGINT;

    v_org1         BIGINT;
    v_org2         BIGINT;

    v_cat_music    BIGINT;
    v_cat_tech     BIGINT;
    v_cat_comedy   BIGINT;
    v_cat_workshop BIGINT;

    v_venue1       BIGINT;
    v_venue2       BIGINT;
    v_venue3       BIGINT;

    v_ev_fest      BIGINT;
    v_ev_summit    BIGINT;
    v_ev_comedy    BIGINT;
    v_ev_past      BIGINT;
    v_ev_empty     BIGINT;
    v_ev_cancelled BIGINT;

    v_tt_fest_ga   BIGINT;
    v_tt_fest_vip  BIGINT;
    v_tt_sum_eb    BIGINT;
    v_tt_sum_std   BIGINT;
    v_tt_com_std   BIGINT;
    v_tt_past_ga   BIGINT;

    v_b1 BIGINT;
    v_b2 BIGINT;
    v_b3 BIGINT;
    v_b4 BIGINT;
    v_b5 BIGINT;
    v_b6 BIGINT;

    v_bi1 BIGINT;
    v_bi2 BIGINT;
    v_bi3 BIGINT;
    v_bi4 BIGINT;
    v_bi5 BIGINT;

    v_t1 BIGINT;
    v_t2 BIGINT;
    v_t3 BIGINT;
BEGIN
    IF EXISTS (SELECT 1 FROM "User") THEN
        RAISE NOTICE 'Existing data detected in "User"; skipping seed insert.';
        RETURN;
    END IF;

    -- 1. Users
    INSERT INTO "User" ("fullName", "email", "passwordHash", "phone", "role")
    VALUES ('Alice Sharma', 'alice@example.com', 'hash_alice', '+919800000001', 'user')
    RETURNING "id" INTO v_user_alice;

    INSERT INTO "User" ("fullName", "email", "passwordHash", "phone", "role")
    VALUES ('Bob Verma', 'bob@example.com', 'hash_bob', '+919800000002', 'user')
    RETURNING "id" INTO v_user_bob;

    INSERT INTO "User" ("fullName", "email", "passwordHash", "phone", "role")
    VALUES ('Carol Nair', 'carol@example.com', 'hash_carol', '+919800000003', 'user')
    RETURNING "id" INTO v_user_carol;

    INSERT INTO "User" ("fullName", "email", "passwordHash", "phone", "role")
    VALUES ('Dave Mehta', 'dave@example.com', 'hash_dave', '+919800000004', 'user')
    RETURNING "id" INTO v_user_dave;

    INSERT INTO "User" ("fullName", "email", "passwordHash", "phone", "role")
    VALUES ('Rhea Kapoor', 'rhea@pulseevents.example.com', 'hash_rhea', '+919800000005', 'organizer')
    RETURNING "id" INTO v_user_org1;

    INSERT INTO "User" ("fullName", "email", "passwordHash", "phone", "role")
    VALUES ('Vikram Rao', 'vikram@devguild.example.com', 'hash_vikram', '+919800000006', 'organizer')
    RETURNING "id" INTO v_user_org2;

    INSERT INTO "User" ("fullName", "email", "passwordHash", "phone", "role")
    VALUES ('Gate Admin', 'gate@buzzbox.example.com', 'hash_admin', '+919800000007', 'admin')
    RETURNING "id" INTO v_user_staff;

    -- 2. Organizers
    INSERT INTO "Organizer" ("userId", "organizationName", "description", "contactEmail")
    VALUES (v_user_org1, 'Pulse Live Events', 'Concerts and comedy nights', 'contact@pulseevents.example.com')
    RETURNING "id" INTO v_org1;

    INSERT INTO "Organizer" ("userId", "organizationName", "description", "contactEmail")
    VALUES (v_user_org2, 'DevGuild Conferences', 'Developer summits and hands-on workshops', 'hello@devguild.example.com')
    RETURNING "id" INTO v_org2;

    -- 3. Categories
    INSERT INTO "Category" ("name", "description") VALUES ('Music', 'Live concerts and festivals') RETURNING "id" INTO v_cat_music;
    INSERT INTO "Category" ("name", "description") VALUES ('Technology', 'Tech conferences and hackathons') RETURNING "id" INTO v_cat_tech;
    INSERT INTO "Category" ("name", "description") VALUES ('Comedy', 'Stand-up and improv shows') RETURNING "id" INTO v_cat_comedy;
    INSERT INTO "Category" ("name", "description") VALUES ('Workshop', 'Hands-on training sessions') RETURNING "id" INTO v_cat_workshop;

    -- 4. Venues
    INSERT INTO "Venue" ("name", "address", "city", "state", "capacity")
    VALUES ('Main Auditorium', '100 Campus Road', 'Bengaluru', 'KA', 500)
    RETURNING "id" INTO v_venue1;

    INSERT INTO "Venue" ("name", "address", "city", "state", "capacity")
    VALUES ('Innovation Hall', '42 Tech Park', 'Hyderabad', 'TS', 250)
    RETURNING "id" INTO v_venue2;

    INSERT INTO "Venue" ("name", "address", "city", "state", "capacity")
    VALUES ('Studio Amphitheatre', '18 Lake View', 'Pune', 'MH', 120)
    RETURNING "id" INTO v_venue3;

    -- 5. Events
    INSERT INTO "Event" ("organizerId", "venueId", "name", "description", "startDate", "endDate", "status")
    VALUES (v_org1, v_venue1, 'BuzzBox Indie Fest', 'Annual indie music festival',
            CURRENT_TIMESTAMP + INTERVAL '14 days', CURRENT_TIMESTAMP + INTERVAL '14 days 5 hours', 'upcoming')
    RETURNING "id" INTO v_ev_fest;

    INSERT INTO "Event" ("organizerId", "venueId", "name", "description", "startDate", "endDate", "status")
    VALUES (v_org2, v_venue2, 'PostgreSQL Systems Summit', 'Deep dive into database internals',
            CURRENT_TIMESTAMP + INTERVAL '21 days', CURRENT_TIMESTAMP + INTERVAL '21 days 8 hours', 'upcoming')
    RETURNING "id" INTO v_ev_summit;

    INSERT INTO "Event" ("organizerId", "venueId", "name", "description", "startDate", "endDate", "status")
    VALUES (v_org1, v_venue3, 'Late Night Stand-up', 'Weekend comedy showcase',
            CURRENT_TIMESTAMP - INTERVAL '1 hour', CURRENT_TIMESTAMP + INTERVAL '2 hours', 'ongoing')
    RETURNING "id" INTO v_ev_comedy;

    INSERT INTO "Event" ("organizerId", "venueId", "name", "description", "startDate", "endDate", "status")
    VALUES (v_org2, v_venue2, 'Cloud Native Bootcamp', 'Completed workshop',
            CURRENT_TIMESTAMP - INTERVAL '10 days', CURRENT_TIMESTAMP - INTERVAL '10 days' + INTERVAL '6 hours', 'completed')
    RETURNING "id" INTO v_ev_past;

    INSERT INTO "Event" ("organizerId", "venueId", "name", "description", "startDate", "endDate", "status")
    VALUES (v_org2, v_venue3, 'Unbooked Lightning Talks', 'Upcoming event with zero confirmed bookings',
            CURRENT_TIMESTAMP + INTERVAL '30 days', CURRENT_TIMESTAMP + INTERVAL '30 days 3 hours', 'upcoming')
    RETURNING "id" INTO v_ev_empty;

    INSERT INTO "Event" ("organizerId", "venueId", "name", "description", "startDate", "endDate", "status")
    VALUES (v_org1, v_venue1, 'Cancelled Acoustic Night', 'Cancelled showcase',
            CURRENT_TIMESTAMP + INTERVAL '5 days', CURRENT_TIMESTAMP + INTERVAL '5 days 3 hours', 'cancelled')
    RETURNING "id" INTO v_ev_cancelled;

    -- 6. EventCategory
    INSERT INTO "EventCategory" ("eventId", "categoryId") VALUES
        (v_ev_fest, v_cat_music),
        (v_ev_fest, v_cat_comedy),
        (v_ev_summit, v_cat_tech),
        (v_ev_summit, v_cat_workshop),
        (v_ev_comedy, v_cat_comedy),
        (v_ev_past, v_cat_tech),
        (v_ev_empty, v_cat_tech);

    -- 7. TicketType (includes <= 20% remaining inventory for Query 6)
    INSERT INTO "TicketType" ("eventId", "name", "price", "totalQuantity", "availableQuantity", "saleStart", "saleEnd")
    VALUES (v_ev_fest, 'General Admission', 499.00, 400, 180, CURRENT_TIMESTAMP - INTERVAL '5 days', CURRENT_TIMESTAMP + INTERVAL '13 days')
    RETURNING "id" INTO v_tt_fest_ga;

    INSERT INTO "TicketType" ("eventId", "name", "price", "totalQuantity", "availableQuantity", "saleStart", "saleEnd")
    VALUES (v_ev_fest, 'VIP Pass', 1499.00, 100, 15, CURRENT_TIMESTAMP - INTERVAL '5 days', CURRENT_TIMESTAMP + INTERVAL '13 days')
    RETURNING "id" INTO v_tt_fest_vip;

    INSERT INTO "TicketType" ("eventId", "name", "price", "totalQuantity", "availableQuantity", "saleStart", "saleEnd")
    VALUES (v_ev_summit, 'Early Bird', 799.00, 100, 10, CURRENT_TIMESTAMP - INTERVAL '7 days', CURRENT_TIMESTAMP + INTERVAL '20 days')
    RETURNING "id" INTO v_tt_sum_eb;

    INSERT INTO "TicketType" ("eventId", "name", "price", "totalQuantity", "availableQuantity", "saleStart", "saleEnd")
    VALUES (v_ev_summit, 'Standard', 1299.00, 150, 120, CURRENT_TIMESTAMP - INTERVAL '7 days', CURRENT_TIMESTAMP + INTERVAL '20 days')
    RETURNING "id" INTO v_tt_sum_std;

    INSERT INTO "TicketType" ("eventId", "name", "price", "totalQuantity", "availableQuantity", "saleStart", "saleEnd")
    VALUES (v_ev_comedy, 'Front Row', 699.00, 120, 12, CURRENT_TIMESTAMP - INTERVAL '5 days', CURRENT_TIMESTAMP + INTERVAL '2 hours')
    RETURNING "id" INTO v_tt_com_std;

    INSERT INTO "TicketType" ("eventId", "name", "price", "totalQuantity", "availableQuantity", "saleStart", "saleEnd")
    VALUES (v_ev_past, 'Workshop Seat', 999.00, 100, 0, CURRENT_TIMESTAMP - INTERVAL '25 days', CURRENT_TIMESTAMP - INTERVAL '11 days')
    RETURNING "id" INTO v_tt_past_ga;

    INSERT INTO "TicketType" ("eventId", "name", "price", "totalQuantity", "availableQuantity", "saleStart", "saleEnd")
    VALUES (v_ev_empty, 'Free RSVP', 0.00, 120, 120, CURRENT_TIMESTAMP - INTERVAL '1 day', CURRENT_TIMESTAMP + INTERVAL '29 days');

    -- 8. Bookings
    INSERT INTO "Booking" ("userId", "eventId", "bookingCode", "totalAmount", "status", "bookingDate")
    VALUES (v_user_alice, v_ev_fest, 'BB-SEED-0001', 2497.00, 'confirmed', CURRENT_TIMESTAMP - INTERVAL '3 days')
    RETURNING "id" INTO v_b1;

    INSERT INTO "Booking" ("userId", "eventId", "bookingCode", "totalAmount", "status", "bookingDate")
    VALUES (v_user_alice, v_ev_summit, 'BB-SEED-0002', 799.00, 'pending', CURRENT_TIMESTAMP - INTERVAL '1 day')
    RETURNING "id" INTO v_b2;

    INSERT INTO "Booking" ("userId", "eventId", "bookingCode", "totalAmount", "status", "bookingDate")
    VALUES (v_user_bob, v_ev_summit, 'BB-SEED-0003', 2098.00, 'confirmed', CURRENT_TIMESTAMP - INTERVAL '2 days')
    RETURNING "id" INTO v_b3;

    INSERT INTO "Booking" ("userId", "eventId", "bookingCode", "totalAmount", "status", "bookingDate")
    VALUES (v_user_carol, v_ev_comedy, 'BB-SEED-0004', 1398.00, 'confirmed', CURRENT_TIMESTAMP - INTERVAL '2 days')
    RETURNING "id" INTO v_b4;

    INSERT INTO "Booking" ("userId", "eventId", "bookingCode", "totalAmount", "status", "bookingDate")
    VALUES (v_user_dave, v_ev_past, 'BB-SEED-0005', 999.00, 'confirmed', CURRENT_TIMESTAMP - INTERVAL '15 days')
    RETURNING "id" INTO v_b5;

    INSERT INTO "Booking" ("userId", "eventId", "bookingCode", "totalAmount", "status", "bookingDate")
    VALUES (v_user_bob, v_ev_cancelled, 'BB-SEED-0006', 499.00, 'cancelled', CURRENT_TIMESTAMP - INTERVAL '4 days')
    RETURNING "id" INTO v_b6;

    -- 9. BookingItems
    INSERT INTO "BookingItem" ("bookingId", "ticketTypeId", "quantity", "price")
    VALUES (v_b1, v_tt_fest_ga, 2, 499.00) RETURNING "id" INTO v_bi1;

    INSERT INTO "BookingItem" ("bookingId", "ticketTypeId", "quantity", "price")
    VALUES (v_b1, v_tt_fest_vip, 1, 1499.00) RETURNING "id" INTO v_bi2;

    INSERT INTO "BookingItem" ("bookingId", "ticketTypeId", "quantity", "price")
    VALUES (v_b2, v_tt_sum_eb, 1, 799.00);

    INSERT INTO "BookingItem" ("bookingId", "ticketTypeId", "quantity", "price")
    VALUES (v_b3, v_tt_sum_eb, 1, 799.00) RETURNING "id" INTO v_bi3;

    INSERT INTO "BookingItem" ("bookingId", "ticketTypeId", "quantity", "price")
    VALUES (v_b3, v_tt_sum_std, 1, 1299.00);

    INSERT INTO "BookingItem" ("bookingId", "ticketTypeId", "quantity", "price")
    VALUES (v_b4, v_tt_com_std, 2, 699.00) RETURNING "id" INTO v_bi4;

    INSERT INTO "BookingItem" ("bookingId", "ticketTypeId", "quantity", "price")
    VALUES (v_b5, v_tt_past_ga, 1, 999.00) RETURNING "id" INTO v_bi5;

    -- 10. Payments (includes failed retry before successful payment, pending, and refunded)
    INSERT INTO "Payment" ("bookingId", "transactionId", "paymentMethod", "amount", "status", "paymentDate")
    VALUES
        (v_b1, 'TXN-SEED-1001A', 'upi', 2497.00, 'failed', CURRENT_TIMESTAMP - INTERVAL '3 days 5 minutes'),
        (v_b1, 'TXN-SEED-1001B', 'upi', 2497.00, 'successful', CURRENT_TIMESTAMP - INTERVAL '3 days'),
        (v_b2, 'TXN-SEED-1002', 'card', 799.00, 'pending', CURRENT_TIMESTAMP - INTERVAL '1 day'),
        (v_b3, 'TXN-SEED-1003', 'card', 2098.00, 'successful', CURRENT_TIMESTAMP - INTERVAL '2 days'),
        (v_b4, 'TXN-SEED-1004', 'upi', 1398.00, 'successful', CURRENT_TIMESTAMP - INTERVAL '2 days'),
        (v_b5, 'TXN-SEED-1005', 'netbanking', 999.00, 'successful', CURRENT_TIMESTAMP - INTERVAL '15 days'),
        (v_b6, 'TXN-SEED-1006', 'card', 499.00, 'refunded', CURRENT_TIMESTAMP - INTERVAL '4 days');

    -- 11. Tickets
    INSERT INTO "Ticket" ("bookingItemId", "ticketCode", "status")
    VALUES (v_bi1, 'TCK-SEED-0001', 'valid') RETURNING "id" INTO v_t1;

    INSERT INTO "Ticket" ("bookingItemId", "ticketCode", "status")
    VALUES (v_bi1, 'TCK-SEED-0002', 'valid');

    INSERT INTO "Ticket" ("bookingItemId", "ticketCode", "status")
    VALUES (v_bi2, 'TCK-SEED-0003', 'valid');

    INSERT INTO "Ticket" ("bookingItemId", "ticketCode", "status")
    VALUES (v_bi3, 'TCK-SEED-0004', 'valid');

    INSERT INTO "Ticket" ("bookingItemId", "ticketCode", "status")
    VALUES (v_bi4, 'TCK-SEED-0005', 'used') RETURNING "id" INTO v_t2;

    INSERT INTO "Ticket" ("bookingItemId", "ticketCode", "status")
    VALUES (v_bi4, 'TCK-SEED-0006', 'valid');

    INSERT INTO "Ticket" ("bookingItemId", "ticketCode", "status")
    VALUES (v_bi5, 'TCK-SEED-0007', 'used') RETURNING "id" INTO v_t3;

    -- 12. CheckIns
    INSERT INTO "CheckIn" ("ticketId", "checkedInAt", "checkedInBy")
    VALUES
        (v_t2, CURRENT_TIMESTAMP - INTERVAL '30 minutes', v_user_staff),
        (v_t3, CURRENT_TIMESTAMP - INTERVAL '10 days', v_user_staff);
END $$;

ANALYZE;

-- Bind real values for parameterized queries (Queries 3 & 8)
SELECT "id" AS user_id FROM "User" WHERE "email" = 'alice@example.com' \gset
SELECT "qrCode" AS qr_code FROM "Ticket" WHERE "ticketCode" = 'TCK-SEED-0001' \gset

\echo '=== Query 1: Browse upcoming events (Run 1: warm-up, Run 2, Run 3) ==='
EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT e."id" AS "eventId", e."name" AS "eventName", e."startDate", e."endDate", e."status",
       o."organizationName", v."name" AS "venueName", v."city",
       STRING_AGG(DISTINCT c."name", ', ' ORDER BY c."name") AS "categories",
       MIN(tt."price") AS "startingPrice"
FROM "Event" e
JOIN "Organizer" o ON o."id" = e."organizerId"
LEFT JOIN "Venue" v ON v."id" = e."venueId"
LEFT JOIN "EventCategory" ec ON ec."eventId" = e."id"
LEFT JOIN "Category" c ON c."id" = ec."categoryId"
LEFT JOIN "TicketType" tt ON tt."eventId" = e."id"
WHERE e."status" = 'upcoming' AND e."startDate" > CURRENT_TIMESTAMP
GROUP BY e."id", e."name", e."startDate", e."endDate", e."status", o."organizationName", v."name", v."city"
ORDER BY e."startDate";

EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT e."id" AS "eventId", e."name" AS "eventName", e."startDate", e."endDate", e."status",
       o."organizationName", v."name" AS "venueName", v."city",
       STRING_AGG(DISTINCT c."name", ', ' ORDER BY c."name") AS "categories",
       MIN(tt."price") AS "startingPrice"
FROM "Event" e
JOIN "Organizer" o ON o."id" = e."organizerId"
LEFT JOIN "Venue" v ON v."id" = e."venueId"
LEFT JOIN "EventCategory" ec ON ec."eventId" = e."id"
LEFT JOIN "Category" c ON c."id" = ec."categoryId"
LEFT JOIN "TicketType" tt ON tt."eventId" = e."id"
WHERE e."status" = 'upcoming' AND e."startDate" > CURRENT_TIMESTAMP
GROUP BY e."id", e."name", e."startDate", e."endDate", e."status", o."organizationName", v."name", v."city"
ORDER BY e."startDate";

EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT e."id" AS "eventId", e."name" AS "eventName", e."startDate", e."endDate", e."status",
       o."organizationName", v."name" AS "venueName", v."city",
       STRING_AGG(DISTINCT c."name", ', ' ORDER BY c."name") AS "categories",
       MIN(tt."price") AS "startingPrice"
FROM "Event" e
JOIN "Organizer" o ON o."id" = e."organizerId"
LEFT JOIN "Venue" v ON v."id" = e."venueId"
LEFT JOIN "EventCategory" ec ON ec."eventId" = e."id"
LEFT JOIN "Category" c ON c."id" = ec."categoryId"
LEFT JOIN "TicketType" tt ON tt."eventId" = e."id"
WHERE e."status" = 'upcoming' AND e."startDate" > CURRENT_TIMESTAMP
GROUP BY e."id", e."name", e."startDate", e."endDate", e."status", o."organizationName", v."name", v."city"
ORDER BY e."startDate";

\echo '=== Query 2: Saleable ticket types (Run 1: warm-up, Run 2, Run 3) ==='
EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT tt."id" AS "ticketTypeId", e."id" AS "eventId", e."name" AS "eventName",
       tt."name" AS "ticketType", tt."price", tt."availableQuantity", tt."totalQuantity",
       ROUND(100.0 * tt."availableQuantity" / tt."totalQuantity", 2) AS "availabilityPercent",
       tt."saleStart", tt."saleEnd"
FROM "TicketType" tt
JOIN "Event" e ON e."id" = tt."eventId"
WHERE e."status" = 'upcoming'
  AND (tt."saleStart" IS NULL OR tt."saleStart" <= CURRENT_TIMESTAMP)
  AND (tt."saleEnd" IS NULL OR tt."saleEnd" >= CURRENT_TIMESTAMP)
  AND tt."availableQuantity" > 0
ORDER BY e."startDate", tt."price";

EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT tt."id" AS "ticketTypeId", e."id" AS "eventId", e."name" AS "eventName",
       tt."name" AS "ticketType", tt."price", tt."availableQuantity", tt."totalQuantity",
       ROUND(100.0 * tt."availableQuantity" / tt."totalQuantity", 2) AS "availabilityPercent",
       tt."saleStart", tt."saleEnd"
FROM "TicketType" tt
JOIN "Event" e ON e."id" = tt."eventId"
WHERE e."status" = 'upcoming'
  AND (tt."saleStart" IS NULL OR tt."saleStart" <= CURRENT_TIMESTAMP)
  AND (tt."saleEnd" IS NULL OR tt."saleEnd" >= CURRENT_TIMESTAMP)
  AND tt."availableQuantity" > 0
ORDER BY e."startDate", tt."price";

EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT tt."id" AS "ticketTypeId", e."id" AS "eventId", e."name" AS "eventName",
       tt."name" AS "ticketType", tt."price", tt."availableQuantity", tt."totalQuantity",
       ROUND(100.0 * tt."availableQuantity" / tt."totalQuantity", 2) AS "availabilityPercent",
       tt."saleStart", tt."saleEnd"
FROM "TicketType" tt
JOIN "Event" e ON e."id" = tt."eventId"
WHERE e."status" = 'upcoming'
  AND (tt."saleStart" IS NULL OR tt."saleStart" <= CURRENT_TIMESTAMP)
  AND (tt."saleEnd" IS NULL OR tt."saleEnd" >= CURRENT_TIMESTAMP)
  AND tt."availableQuantity" > 0
ORDER BY e."startDate", tt."price";

\echo '=== Query 3: Customer booking history (Run 1: warm-up, Run 2, Run 3) ==='
EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
WITH booking_tickets AS (
    SELECT bi."bookingId", STRING_AGG(bi."quantity"::TEXT || ' × ' || tt."name", ', ' ORDER BY tt."name") AS "tickets"
    FROM "BookingItem" bi
    JOIN "TicketType" tt ON tt."id" = bi."ticketTypeId"
    GROUP BY bi."bookingId"
), booking_payments AS (
    SELECT p."bookingId", COALESCE(MAX(p."status") FILTER (WHERE p."status" = 'successful'), MAX(p."status")) AS "paymentStatus"
    FROM "Payment" p
    GROUP BY p."bookingId"
)
SELECT b."id" AS "bookingId", b."bookingCode", b."bookingDate", b."status" AS "bookingStatus", b."totalAmount",
       e."name" AS "eventName", e."startDate", COALESCE(bt."tickets", 'No tickets') AS "tickets", bp."paymentStatus"
FROM "Booking" b
JOIN "Event" e ON e."id" = b."eventId"
LEFT JOIN booking_tickets bt ON bt."bookingId" = b."id"
LEFT JOIN booking_payments bp ON bp."bookingId" = b."id"
WHERE b."userId" = :user_id
ORDER BY b."bookingDate" DESC;

EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
WITH booking_tickets AS (
    SELECT bi."bookingId", STRING_AGG(bi."quantity"::TEXT || ' × ' || tt."name", ', ' ORDER BY tt."name") AS "tickets"
    FROM "BookingItem" bi
    JOIN "TicketType" tt ON tt."id" = bi."ticketTypeId"
    GROUP BY bi."bookingId"
), booking_payments AS (
    SELECT p."bookingId", COALESCE(MAX(p."status") FILTER (WHERE p."status" = 'successful'), MAX(p."status")) AS "paymentStatus"
    FROM "Payment" p
    GROUP BY p."bookingId"
)
SELECT b."id" AS "bookingId", b."bookingCode", b."bookingDate", b."status" AS "bookingStatus", b."totalAmount",
       e."name" AS "eventName", e."startDate", COALESCE(bt."tickets", 'No tickets') AS "tickets", bp."paymentStatus"
FROM "Booking" b
JOIN "Event" e ON e."id" = b."eventId"
LEFT JOIN booking_tickets bt ON bt."bookingId" = b."id"
LEFT JOIN booking_payments bp ON bp."bookingId" = b."id"
WHERE b."userId" = :user_id
ORDER BY b."bookingDate" DESC;

EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
WITH booking_tickets AS (
    SELECT bi."bookingId", STRING_AGG(bi."quantity"::TEXT || ' × ' || tt."name", ', ' ORDER BY tt."name") AS "tickets"
    FROM "BookingItem" bi
    JOIN "TicketType" tt ON tt."id" = bi."ticketTypeId"
    GROUP BY bi."bookingId"
), booking_payments AS (
    SELECT p."bookingId", COALESCE(MAX(p."status") FILTER (WHERE p."status" = 'successful'), MAX(p."status")) AS "paymentStatus"
    FROM "Payment" p
    GROUP BY p."bookingId"
)
SELECT b."id" AS "bookingId", b."bookingCode", b."bookingDate", b."status" AS "bookingStatus", b."totalAmount",
       e."name" AS "eventName", e."startDate", COALESCE(bt."tickets", 'No tickets') AS "tickets", bp."paymentStatus"
FROM "Booking" b
JOIN "Event" e ON e."id" = b."eventId"
LEFT JOIN booking_tickets bt ON bt."bookingId" = b."id"
LEFT JOIN booking_payments bp ON bp."bookingId" = b."id"
WHERE b."userId" = :user_id
ORDER BY b."bookingDate" DESC;

\echo '=== Query 4: Event sales report (Run 1: warm-up, Run 2, Run 3) ==='
EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
WITH successful_payments AS (
    SELECT p."bookingId", SUM(p."amount") AS "revenue"
    FROM "Payment" p WHERE p."status" = 'successful' GROUP BY p."bookingId"
), confirmed_ticket_counts AS (
    SELECT b."eventId", SUM(bi."quantity") AS "ticketsSold"
    FROM "Booking" b JOIN "BookingItem" bi ON bi."bookingId" = b."id"
    WHERE b."status" = 'confirmed' GROUP BY b."eventId"
), revenue_by_event AS (
    SELECT b."eventId", COUNT(DISTINCT b."id") AS "paidBookings", SUM(sp."revenue") AS "revenue"
    FROM "Booking" b JOIN successful_payments sp ON sp."bookingId" = b."id"
    WHERE b."status" = 'confirmed' GROUP BY b."eventId"
)
SELECT e."id" AS "eventId", e."name" AS "eventName",
       COALESCE(ctc."ticketsSold", 0) AS "ticketsSold",
       COALESCE(rbe."paidBookings", 0) AS "paidBookings",
       COALESCE(rbe."revenue", 0.00) AS "revenue"
FROM "Event" e
LEFT JOIN confirmed_ticket_counts ctc ON ctc."eventId" = e."id"
LEFT JOIN revenue_by_event rbe ON rbe."eventId" = e."id"
ORDER BY "revenue" DESC, "ticketsSold" DESC, e."startDate" DESC;

EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
WITH successful_payments AS (
    SELECT p."bookingId", SUM(p."amount") AS "revenue"
    FROM "Payment" p WHERE p."status" = 'successful' GROUP BY p."bookingId"
), confirmed_ticket_counts AS (
    SELECT b."eventId", SUM(bi."quantity") AS "ticketsSold"
    FROM "Booking" b JOIN "BookingItem" bi ON bi."bookingId" = b."id"
    WHERE b."status" = 'confirmed' GROUP BY b."eventId"
), revenue_by_event AS (
    SELECT b."eventId", COUNT(DISTINCT b."id") AS "paidBookings", SUM(sp."revenue") AS "revenue"
    FROM "Booking" b JOIN successful_payments sp ON sp."bookingId" = b."id"
    WHERE b."status" = 'confirmed' GROUP BY b."eventId"
)
SELECT e."id" AS "eventId", e."name" AS "eventName",
       COALESCE(ctc."ticketsSold", 0) AS "ticketsSold",
       COALESCE(rbe."paidBookings", 0) AS "paidBookings",
       COALESCE(rbe."revenue", 0.00) AS "revenue"
FROM "Event" e
LEFT JOIN confirmed_ticket_counts ctc ON ctc."eventId" = e."id"
LEFT JOIN revenue_by_event rbe ON rbe."eventId" = e."id"
ORDER BY "revenue" DESC, "ticketsSold" DESC, e."startDate" DESC;

EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
WITH successful_payments AS (
    SELECT p."bookingId", SUM(p."amount") AS "revenue"
    FROM "Payment" p WHERE p."status" = 'successful' GROUP BY p."bookingId"
), confirmed_ticket_counts AS (
    SELECT b."eventId", SUM(bi."quantity") AS "ticketsSold"
    FROM "Booking" b JOIN "BookingItem" bi ON bi."bookingId" = b."id"
    WHERE b."status" = 'confirmed' GROUP BY b."eventId"
), revenue_by_event AS (
    SELECT b."eventId", COUNT(DISTINCT b."id") AS "paidBookings", SUM(sp."revenue") AS "revenue"
    FROM "Booking" b JOIN successful_payments sp ON sp."bookingId" = b."id"
    WHERE b."status" = 'confirmed' GROUP BY b."eventId"
)
SELECT e."id" AS "eventId", e."name" AS "eventName",
       COALESCE(ctc."ticketsSold", 0) AS "ticketsSold",
       COALESCE(rbe."paidBookings", 0) AS "paidBookings",
       COALESCE(rbe."revenue", 0.00) AS "revenue"
FROM "Event" e
LEFT JOIN confirmed_ticket_counts ctc ON ctc."eventId" = e."id"
LEFT JOIN revenue_by_event rbe ON rbe."eventId" = e."id"
ORDER BY "revenue" DESC, "ticketsSold" DESC, e."startDate" DESC;

\echo '=== Query 5: Capacity and check-in report (Run 1: warm-up, Run 2, Run 3) ==='
EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
WITH confirmed_tickets AS (
    SELECT b."eventId", SUM(bi."quantity") AS "ticketsSold"
    FROM "Booking" b JOIN "BookingItem" bi ON bi."bookingId" = b."id"
    WHERE b."status" = 'confirmed' GROUP BY b."eventId"
), event_check_ins AS (
    SELECT b."eventId", COUNT(ci."id") AS "checkedIn"
    FROM "Booking" b
    JOIN "BookingItem" bi ON bi."bookingId" = b."id"
    JOIN "Ticket" t ON t."bookingItemId" = bi."id"
    JOIN "CheckIn" ci ON ci."ticketId" = t."id"
    GROUP BY b."eventId"
)
SELECT e."id" AS "eventId", e."name" AS "eventName", v."name" AS "venueName", v."capacity",
       COALESCE(ct."ticketsSold", 0) AS "ticketsSold",
       COALESCE(eci."checkedIn", 0) AS "checkedIn",
       v."capacity" - COALESCE(ct."ticketsSold", 0) AS "remainingCapacity"
FROM "Event" e
JOIN "Venue" v ON v."id" = e."venueId"
LEFT JOIN confirmed_tickets ct ON ct."eventId" = e."id"
LEFT JOIN event_check_ins eci ON eci."eventId" = e."id"
ORDER BY e."startDate" DESC;

EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
WITH confirmed_tickets AS (
    SELECT b."eventId", SUM(bi."quantity") AS "ticketsSold"
    FROM "Booking" b JOIN "BookingItem" bi ON bi."bookingId" = b."id"
    WHERE b."status" = 'confirmed' GROUP BY b."eventId"
), event_check_ins AS (
    SELECT b."eventId", COUNT(ci."id") AS "checkedIn"
    FROM "Booking" b
    JOIN "BookingItem" bi ON bi."bookingId" = b."id"
    JOIN "Ticket" t ON t."bookingItemId" = bi."id"
    JOIN "CheckIn" ci ON ci."ticketId" = t."id"
    GROUP BY b."eventId"
)
SELECT e."id" AS "eventId", e."name" AS "eventName", v."name" AS "venueName", v."capacity",
       COALESCE(ct."ticketsSold", 0) AS "ticketsSold",
       COALESCE(eci."checkedIn", 0) AS "checkedIn",
       v."capacity" - COALESCE(ct."ticketsSold", 0) AS "remainingCapacity"
FROM "Event" e
JOIN "Venue" v ON v."id" = e."venueId"
LEFT JOIN confirmed_tickets ct ON ct."eventId" = e."id"
LEFT JOIN event_check_ins eci ON eci."eventId" = e."id"
ORDER BY e."startDate" DESC;

EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
WITH confirmed_tickets AS (
    SELECT b."eventId", SUM(bi."quantity") AS "ticketsSold"
    FROM "Booking" b JOIN "BookingItem" bi ON bi."bookingId" = b."id"
    WHERE b."status" = 'confirmed' GROUP BY b."eventId"
), event_check_ins AS (
    SELECT b."eventId", COUNT(ci."id") AS "checkedIn"
    FROM "Booking" b
    JOIN "BookingItem" bi ON bi."bookingId" = b."id"
    JOIN "Ticket" t ON t."bookingItemId" = bi."id"
    JOIN "CheckIn" ci ON ci."ticketId" = t."id"
    GROUP BY b."eventId"
)
SELECT e."id" AS "eventId", e."name" AS "eventName", v."name" AS "venueName", v."capacity",
       COALESCE(ct."ticketsSold", 0) AS "ticketsSold",
       COALESCE(eci."checkedIn", 0) AS "checkedIn",
       v."capacity" - COALESCE(ct."ticketsSold", 0) AS "remainingCapacity"
FROM "Event" e
JOIN "Venue" v ON v."id" = e."venueId"
LEFT JOIN confirmed_tickets ct ON ct."eventId" = e."id"
LEFT JOIN event_check_ins eci ON eci."eventId" = e."id"
ORDER BY e."startDate" DESC;

\echo '=== Query 6: Low-inventory ticket types (Run 1: warm-up, Run 2, Run 3) ==='
EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT e."id" AS "eventId", e."name" AS "eventName", tt."id" AS "ticketTypeId", tt."name" AS "ticketType",
       tt."availableQuantity", tt."totalQuantity",
       ROUND(100.0 * tt."availableQuantity" / tt."totalQuantity", 2) AS "availabilityPercent"
FROM "TicketType" tt
JOIN "Event" e ON e."id" = tt."eventId"
WHERE e."status" IN ('upcoming', 'ongoing')
  AND tt."availableQuantity" <= tt."totalQuantity" * 0.20
ORDER BY "availabilityPercent", e."startDate";

EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT e."id" AS "eventId", e."name" AS "eventName", tt."id" AS "ticketTypeId", tt."name" AS "ticketType",
       tt."availableQuantity", tt."totalQuantity",
       ROUND(100.0 * tt."availableQuantity" / tt."totalQuantity", 2) AS "availabilityPercent"
FROM "TicketType" tt
JOIN "Event" e ON e."id" = tt."eventId"
WHERE e."status" IN ('upcoming', 'ongoing')
  AND tt."availableQuantity" <= tt."totalQuantity" * 0.20
ORDER BY "availabilityPercent", e."startDate";

EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT e."id" AS "eventId", e."name" AS "eventName", tt."id" AS "ticketTypeId", tt."name" AS "ticketType",
       tt."availableQuantity", tt."totalQuantity",
       ROUND(100.0 * tt."availableQuantity" / tt."totalQuantity", 2) AS "availabilityPercent"
FROM "TicketType" tt
JOIN "Event" e ON e."id" = tt."eventId"
WHERE e."status" IN ('upcoming', 'ongoing')
  AND tt."availableQuantity" <= tt."totalQuantity" * 0.20
ORDER BY "availabilityPercent", e."startDate";

\echo '=== Query 7: Top customers (Run 1: warm-up, Run 2, Run 3) ==='
EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT u."id" AS "userId", u."fullName", u."email",
       COUNT(DISTINCT b."id") AS "confirmedBookings", SUM(p."amount") AS "totalSpent"
FROM "User" u
JOIN "Booking" b ON b."userId" = u."id"
JOIN "Payment" p ON p."bookingId" = b."id"
WHERE b."status" = 'confirmed' AND p."status" = 'successful'
GROUP BY u."id", u."fullName", u."email"
ORDER BY "totalSpent" DESC, "confirmedBookings" DESC
LIMIT 10;

EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT u."id" AS "userId", u."fullName", u."email",
       COUNT(DISTINCT b."id") AS "confirmedBookings", SUM(p."amount") AS "totalSpent"
FROM "User" u
JOIN "Booking" b ON b."userId" = u."id"
JOIN "Payment" p ON p."bookingId" = b."id"
WHERE b."status" = 'confirmed' AND p."status" = 'successful'
GROUP BY u."id", u."fullName", u."email"
ORDER BY "totalSpent" DESC, "confirmedBookings" DESC
LIMIT 10;

EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT u."id" AS "userId", u."fullName", u."email",
       COUNT(DISTINCT b."id") AS "confirmedBookings", SUM(p."amount") AS "totalSpent"
FROM "User" u
JOIN "Booking" b ON b."userId" = u."id"
JOIN "Payment" p ON p."bookingId" = b."id"
WHERE b."status" = 'confirmed' AND p."status" = 'successful'
GROUP BY u."id", u."fullName", u."email"
ORDER BY "totalSpent" DESC, "confirmedBookings" DESC
LIMIT 10;

\echo '=== Query 8: QR-ticket validation (Run 1: warm-up, Run 2, Run 3) ==='
EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT t."id" AS "ticketId", t."ticketCode", t."status" AS "ticketStatus",
       e."id" AS "eventId", e."name" AS "eventName", e."startDate",
       u."fullName" AS "guestName", ci."checkedInAt",
       CASE
           WHEN b."status" <> 'confirmed' THEN 'invalid booking'
           WHEN t."status" <> 'valid' THEN 'ticket is not valid'
           WHEN ci."id" IS NOT NULL THEN 'already checked in'
           WHEN e."status" = 'cancelled' THEN 'event cancelled'
           ELSE 'eligible for check-in'
       END AS "checkInResult"
FROM "Ticket" t
JOIN "BookingItem" bi ON bi."id" = t."bookingItemId"
JOIN "Booking" b ON b."id" = bi."bookingId"
JOIN "Event" e ON e."id" = b."eventId"
JOIN "User" u ON u."id" = b."userId"
LEFT JOIN "CheckIn" ci ON ci."ticketId" = t."id"
WHERE t."qrCode" = :'qr_code'::UUID;

EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT t."id" AS "ticketId", t."ticketCode", t."status" AS "ticketStatus",
       e."id" AS "eventId", e."name" AS "eventName", e."startDate",
       u."fullName" AS "guestName", ci."checkedInAt",
       CASE
           WHEN b."status" <> 'confirmed' THEN 'invalid booking'
           WHEN t."status" <> 'valid' THEN 'ticket is not valid'
           WHEN ci."id" IS NOT NULL THEN 'already checked in'
           WHEN e."status" = 'cancelled' THEN 'event cancelled'
           ELSE 'eligible for check-in'
       END AS "checkInResult"
FROM "Ticket" t
JOIN "BookingItem" bi ON bi."id" = t."bookingItemId"
JOIN "Booking" b ON b."id" = bi."bookingId"
JOIN "Event" e ON e."id" = b."eventId"
JOIN "User" u ON u."id" = b."userId"
LEFT JOIN "CheckIn" ci ON ci."ticketId" = t."id"
WHERE t."qrCode" = :'qr_code'::UUID;

EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT t."id" AS "ticketId", t."ticketCode", t."status" AS "ticketStatus",
       e."id" AS "eventId", e."name" AS "eventName", e."startDate",
       u."fullName" AS "guestName", ci."checkedInAt",
       CASE
           WHEN b."status" <> 'confirmed' THEN 'invalid booking'
           WHEN t."status" <> 'valid' THEN 'ticket is not valid'
           WHEN ci."id" IS NOT NULL THEN 'already checked in'
           WHEN e."status" = 'cancelled' THEN 'event cancelled'
           ELSE 'eligible for check-in'
       END AS "checkInResult"
FROM "Ticket" t
JOIN "BookingItem" bi ON bi."id" = t."bookingItemId"
JOIN "Booking" b ON b."id" = bi."bookingId"
JOIN "Event" e ON e."id" = b."eventId"
JOIN "User" u ON u."id" = b."userId"
LEFT JOIN "CheckIn" ci ON ci."ticketId" = t."id"
WHERE t."qrCode" = :'qr_code'::UUID;

\echo '=== Query 9: Organizer performance (Run 1: warm-up, Run 2, Run 3) ==='
EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
WITH sales AS (
    SELECT b."eventId", SUM(p."amount") AS "revenue"
    FROM "Booking" b JOIN "Payment" p ON p."bookingId" = b."id"
    WHERE b."status" = 'confirmed' AND p."status" = 'successful'
    GROUP BY b."eventId"
)
SELECT o."id" AS "organizerId", o."organizationName",
       COUNT(e."id") AS "eventCount",
       COUNT(e."id") FILTER (WHERE e."status" = 'upcoming') AS "upcomingEvents",
       COALESCE(SUM(s."revenue"), 0.00) AS "totalRevenue"
FROM "Organizer" o
LEFT JOIN "Event" e ON e."organizerId" = o."id"
LEFT JOIN sales s ON s."eventId" = e."id"
GROUP BY o."id", o."organizationName"
ORDER BY "totalRevenue" DESC, "eventCount" DESC;

EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
WITH sales AS (
    SELECT b."eventId", SUM(p."amount") AS "revenue"
    FROM "Booking" b JOIN "Payment" p ON p."bookingId" = b."id"
    WHERE b."status" = 'confirmed' AND p."status" = 'successful'
    GROUP BY b."eventId"
)
SELECT o."id" AS "organizerId", o."organizationName",
       COUNT(e."id") AS "eventCount",
       COUNT(e."id") FILTER (WHERE e."status" = 'upcoming') AS "upcomingEvents",
       COALESCE(SUM(s."revenue"), 0.00) AS "totalRevenue"
FROM "Organizer" o
LEFT JOIN "Event" e ON e."organizerId" = o."id"
LEFT JOIN sales s ON s."eventId" = e."id"
GROUP BY o."id", o."organizationName"
ORDER BY "totalRevenue" DESC, "eventCount" DESC;

EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
WITH sales AS (
    SELECT b."eventId", SUM(p."amount") AS "revenue"
    FROM "Booking" b JOIN "Payment" p ON p."bookingId" = b."id"
    WHERE b."status" = 'confirmed' AND p."status" = 'successful'
    GROUP BY b."eventId"
)
SELECT o."id" AS "organizerId", o."organizationName",
       COUNT(e."id") AS "eventCount",
       COUNT(e."id") FILTER (WHERE e."status" = 'upcoming') AS "upcomingEvents",
       COALESCE(SUM(s."revenue"), 0.00) AS "totalRevenue"
FROM "Organizer" o
LEFT JOIN "Event" e ON e."organizerId" = o."id"
LEFT JOIN sales s ON s."eventId" = e."id"
GROUP BY o."id", o."organizationName"
ORDER BY "totalRevenue" DESC, "eventCount" DESC;

\echo '=== Query 10: Events without confirmed bookings (Run 1: warm-up, Run 2, Run 3) ==='
EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT e."id" AS "eventId", e."name" AS "eventName", e."startDate", o."organizationName"
FROM "Event" e
JOIN "Organizer" o ON o."id" = e."organizerId"
WHERE e."status" = 'upcoming'
  AND NOT EXISTS (
      SELECT 1 FROM "Booking" b
      WHERE b."eventId" = e."id" AND b."status" = 'confirmed'
  )
ORDER BY e."startDate";

EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT e."id" AS "eventId", e."name" AS "eventName", e."startDate", o."organizationName"
FROM "Event" e
JOIN "Organizer" o ON o."id" = e."organizerId"
WHERE e."status" = 'upcoming'
  AND NOT EXISTS (
      SELECT 1 FROM "Booking" b
      WHERE b."eventId" = e."id" AND b."status" = 'confirmed'
  )
ORDER BY e."startDate";

EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT e."id" AS "eventId", e."name" AS "eventName", e."startDate", o."organizationName"
FROM "Event" e
JOIN "Organizer" o ON o."id" = e."organizerId"
WHERE e."status" = 'upcoming'
  AND NOT EXISTS (
      SELECT 1 FROM "Booking" b
      WHERE b."eventId" = e."id" AND b."status" = 'confirmed'
  )
ORDER BY e."startDate";
