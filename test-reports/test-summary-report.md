# Test Summary Report — Online Shop Database

## Objective

Verify the schema, data constraints, referential integrity, order totals and transaction behavior of a local e-commerce database. This is a manual educational exercise and a reproducible portfolio fixture.

## Environment

macOS (Apple Silicon), MySQL Community Server (client reported 26.10.0), InnoDB. Database: `shop_qa`. The exact server version and SQL mode were not captured; use strict mode and a MySQL version that enforces CHECK constraints on rerun.

## Results

| Area | Designed | Pass | Reconfirm |
|---|---:|---:|---:|
| Customers | 5 | 5 | 0 |
| Products | 8 | 8 | 0 |
| Referential integrity | 4 | 2 | 2 |
| Data validation | 6 | 5 | 1 |
| Transactions | 3 | 1 | 2 |
| Total | 26 | 21 | 5 |

No confirmed failing test against stated schema requirements. Five cases require individual verification before claiming a full pass. DB-TC-005 passed against the limited schema, not a requirement to reject invalid emails. Evidence comes from the user's manual execution reports and terminal output, not an independently rerun automated suite.

## Key observations

- Duplicate email and missing mandatory customer fields were rejected.
- Negative price and stock were rejected with MySQL error 3819.
- Missing customer reference was rejected with 1452; removing a referenced customer was rejected with 1451.
- Paid order sum: 1550.00. Stored totals matched calculated totals for the four seeded orders. The mismatch query returned no rows on the valid fixture.
- In the rollback exercise, a deliberately invalid stock change produced 3819 and successful earlier changes could be reverted by explicit ROLLBACK, confirmed by the tester.

## Limitations and follow-up

- Reconfirm 015 and 016 separately; capture the correct discrepancy output for 023, and confirm post-commit and post-rollback results for 024 and 025.
- The schema permits an invalid email format and explicit NULL for created_at; confirm requirements before raising defects.
- Status is free text; a whitelist may be needed if business rules require it.
- A nonnegative order total is not automatically verified against line items. Current reconciliation uses current product prices; a production system should preserve the price at purchase and account for discounts/tax if applicable.
- The INNER JOIN reconciliation excludes orders with no items; a supplemental LEFT JOIN query is included for future checks.
- No application layer, automatic stock reservation, concurrency, load testing, security testing or complete checkout workflow was tested.

## Conclusion

Core database behavior was successfully demonstrated within the stated educational scope. This report is not a production release sign-off. Complete the five evidence gaps and clarify business requirements before broader quality conclusions.
