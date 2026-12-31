# SQL Database QA — Online Shop

A hands-on manual database testing portfolio project using MySQL and a fictional e-commerce database.

## Scope

- Schema and constraints: primary/foreign keys, UNIQUE, NOT NULL, CHECK, DEFAULT.
- Positive and negative INSERT tests, boundary values for prices and stock.
- Referential integrity, multi-table JOINs, aggregate queries and data reconciliation.
- Transaction testing: COMMIT, ROLLBACK and recovery after a failed statement.

## Database model

```mermaid
erDiagram
    CUSTOMERS ||--o{ ORDERS : places
    ORDERS ||--o{ ORDER_ITEMS : contains
    PRODUCTS ||--o{ ORDER_ITEMS : referenced_by
```

## How to reproduce

Requires MySQL with enforced CHECK constraints (8.0.16+), InnoDB, and a **fresh disposable local** database. The scripts create `shop_qa`; do not run them against a production database or an existing database containing important data. No credentials are included.

1. Run `mysql -u root -p < database/schema.sql`.
2. Run `mysql -u root -p < database/seed_data.sql`.
3. In an interactive MySQL session, run each requested test separately using the SQL in [queries](queries/). Negative statements deliberately return errors. Do not stop the session before the specified ROLLBACK.
4. Compare output to the [test cases](test-cases/database-test-cases.md). Run validation before transaction scenarios; reset to a fresh fixture for a full rerun.

## Project files

| File | Purpose |
|---|---|
| [Schema](database/schema.sql) | Four related tables and constraints |
| [Seed data](database/seed_data.sql) | Deterministic sample customers, items and orders |
| [Constraint tests](queries/constraint_testing.sql) | Positive, negative and boundary tests |
| [Validation queries](queries/data_validation.sql) | JOINs, totals and discrepancy detection |
| [Supplemental SQL practice](queries/supplemental_sql_practice.sql) | 10 additional review exercises: joins, aggregates, subqueries and validation (adapted, not executed) |
| [Payment integrity practice](queries/payment_integrity_practice.sql) | 10 read-only checks against an isolated, intentionally defective temporary fixture: orphan records, invalid fields/statuses, payment reconciliation, EXISTS and NOT EXISTS (reconstructed; not executed on MySQL) |
| [Conditional SQL practice (Dec 28)](queries/conditional_sql_practice_2026-12-28.sql) | Nine exercises: CASE WHEN, conditional aggregation, COALESCE, NULLIF and payment reconciliation (reconstructed from guided practice; 9/9 result sets matched in a SQLite smoke check, not run on MySQL) |
| [UNION and date practice (Dec 29)](queries/union_date_practice_2026-12-29.sql) | 12 guided exercises: UNION, UNION ALL, duplicate detection, aggregation, date calculations and delivery/payment SLA checks (12/12 expected result sets matched in dialect-adapted SQLite smoke check; not run on MySQL) |
| [CTE and window functions (Dec 31)](queries/cte_window_practice_2026-12-31.sql) | 15 guided exercises: CTEs, payment reconciliation, ranking, duplicate detection, LAG/LEAD and running totals (15/15 expected result sets matched in SQLite smoke check; not run on MySQL) |
| [Transaction tests](queries/transaction_testing.sql) | COMMIT, inventory boundary and atomic rollback |
| [Test cases](test-cases/database-test-cases.md) | 26 documented scenarios |
| [Test summary](test-reports/test-summary-report.md) | Reported outcomes and gaps |

## Execution notes

Manual practice on macOS (Apple Silicon), MySQL Community Server, reported client version 26.10.0. The scripts reconstruct the exercises from the practice session; they have not been independently rerun as a complete suite. The report distinguishes observed results, partial evidence and results requiring reconfirmation.

This is a database-only learning project, not an end-to-end checkout application. Stock and order totals are changed manually in the sample. See the report for business-rule limitations.