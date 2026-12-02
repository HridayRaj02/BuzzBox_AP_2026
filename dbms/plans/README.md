# BuzzBox DBMS Plans

This directory contains the operational, implementation, and optimization plans derived from the BuzzBox DBMS deliverables:

- [01_normalization.md](../01_normalization.md) — Normalization walkthrough (note: currently documents a campus-feed example rather than the event-ticketing schema)
- [02_er_diagram.png](../02_er_diagram.png) — Entity-Relationship diagram for the Event Ticket Booking System
- [03_schema.sql](../03_schema.sql) — PostgreSQL DDL (12 tables, constraints, and 7 secondary indexes)
- [04_queries.sql](../04_queries.sql) — 10 read-only application and reporting queries
- [05_query_timings.md](../05_query_timings.md) — Benchmark protocol and timing result sheet

## Files in `plans/`

| File | Purpose |
| --- | --- |
| [01_query_benchmark_and_explain_plan.md](./01_query_benchmark_and_explain_plan.md) | Step-by-step plan to seed representative data, execute `EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)` on Queries 1–10, inspect expected access paths, and populate [05_query_timings.md](../05_query_timings.md). |
| [02_backend_transaction_implementation_plan.md](./02_backend_transaction_implementation_plan.md) | Transactional write-path implementation plan covering ticket inventory reservation, booking lifecycle, payment reconciliation, QR ticket issuance, and gate check-in. |
| [03_schema_and_indexing_optimization_plan.md](./03_schema_and_indexing_optimization_plan.md) | Normalization alignment plan, missing foreign-key and composite index recommendations, constraint hardening, and query-shape tuning for `03_schema.sql` and `04_queries.sql`. |
| [seed_and_explain.sql](./seed_and_explain.sql) | Reproducible PostgreSQL seed data script and `EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)` runner for `psql` to generate real query plans and timings. |

## Execution Order

1. **Benchmark baseline**: Run `03_schema.sql` and `plans/seed_and_explain.sql` in PostgreSQL 16+ following `01_query_benchmark_and_explain_plan.md` to record baseline `Execution Time` values into `05_query_timings.md`.
2. **Backend write paths**: Implement the booking, payment, and check-in transactions specified in `02_backend_transaction_implementation_plan.md` so application writes preserve every invariant assumed by `04_queries.sql`.
3. **Schema & index hardening**: Apply the incremental index and constraint updates in `03_schema_and_indexing_optimization_plan.md`, re-run `ANALYZE;`, and compare post-index timings against the baseline.
