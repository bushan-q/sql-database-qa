# Database Test Cases

**Environment:** local MySQL, InnoDB, macOS. Use a fresh seeded `shop_qa` database. Test IDs map to SQL comments in the [constraint](../queries/constraint_testing.sql), [validation](../queries/data_validation.sql) and [transaction](../queries/transaction_testing.sql) scripts. Run cases in numeric order, with 024 committed once before 025–026. RECONFIRM means incomplete execution evidence, not a demonstrated failure. Results are based on the manual session, not fabricated logs.

| ID | Area | Scenario | Steps / data | Expected result | Actual result | Status |
|---|---|---|---|---|---|---|
| DB-TC-001 | Customers | Valid customer | Insert David; select by email. | Row exists; generated ID and timestamp. | Customer saved; values correct. | PASS |
| DB-TC-002 | Customers | Duplicate email | Insert another customer with David's email. | Rejected by UNIQUE. | Rejected (user report; code not captured). | PASS |
| DB-TC-003 | Customers | Missing name | Insert customer without name. | Rejected by NOT NULL in strict mode. | Rejected (user report; code not captured). | PASS |
| DB-TC-004 | Customers | Missing email | Insert customer without email. | Rejected by NOT NULL in strict mode. | Rejected (user report; code not captured). | PASS |
| DB-TC-005 | Customers | Invalid email format | Insert Test User1 with email abc. | Accepted under current schema (no format rule). | Accepted. | PASS (scope only) |
| DB-TC-006 | Products | Valid product | Insert price 100, stock 10. | Row inserted. | Query OK, 1 row affected. | PASS |
| DB-TC-007 | Products | Negative price | Insert price -0.01, stock 10. | Rejected by price CHECK. | 3819, products_chk_1. | PASS |
| DB-TC-008 | Products | Zero price | Insert price 0, stock 10. | Row inserted. | Query OK. | PASS |
| DB-TC-009 | Products | Minimum positive price | Insert price 0.01, stock 10. | Row inserted. | Query OK (name QA Test 007). | PASS |
| DB-TC-010 | Products | Negative stock | Insert price 100, stock -1. | Rejected by stock CHECK. | 3819, products_chk_2. | PASS |
| DB-TC-011 | Products | Zero stock | Insert price 100, stock 0. | Row inserted. | Query OK. | PASS |
| DB-TC-012 | Products | Stock of one | Insert price 100, stock 1. | Row inserted. | Query OK. | PASS |
| DB-TC-013 | Products | Default stock | Insert without stock; select row. | Stock = 0. | Query OK; stock 0 confirmed. | PASS |
| DB-TC-014 | Integrity | Invalid customer | Insert order with customer_id 99999. | Rejected (1452). | 1452, orders_ibfk_1. | PASS |
| DB-TC-015 | Integrity | Invalid order | Insert item with order_id 99999 and product_id 1. | Rejected (1452). | 1452 reported for either 015 or 016, not individually identified. | RECONFIRM |
| DB-TC-016 | Integrity | Invalid product | Insert item with order_id 1 and product_id 99999. | Rejected (1452). | 1452 reported for either 015 or 016, not individually identified. | RECONFIRM |
| DB-TC-017 | Integrity | Delete referenced customer | Delete customer id 1; rollback safety guard. | Rejected (1451). | 1451 reported. | PASS |
| DB-TC-018 | Validation | Customer/order JOIN | Join customers and orders on customer_id. | Four expected orders and customer names. | Four expected rows. | PASS |
| DB-TC-019 | Validation | Customers without orders | LEFT JOIN then filter orders.id IS NULL. | Emma, Maria, David, Test User1 after customer tests. | All four names returned. | PASS |
| DB-TC-020 | Validation | Paid order total | SUM total_price for paid orders. | 1550.00. | 1550.00. | PASS |
| DB-TC-021 | Validation | Order total reconciliation | Join orders, order_items and products; aggregate by order. | Four equal stored/calculated totals. | 850, 1200, 250, 700 all matched. | PASS |
| DB-TC-022 | Validation | Detect mismatched totals | Filter grouped results with HAVING totals differ. | Empty set on valid fixture. | Empty set. | PASS |
| DB-TC-023 | Validation | Injected mismatch + rollback | Start transaction; change order 1 to 900; run mismatch query; rollback. | Only order 1 differs (900 vs 850); rollback restores 850. | Update succeeded and 850 restored; correct mismatch query output before rollback not captured. | RECONFIRM |
| DB-TC-024 | Transactions | Commit inventory change | Start at 15; subtract 2; commit; select. | 13 after COMMIT. | 13 observed; explicit post-COMMIT timing not documented. | RECONFIRM |
| DB-TC-025 | Transactions | Overdraw stock | Start at 13; subtract 14; rollback; verify. | 3819 and stock remains 13. | 3819 reported; post-rollback SELECT not separately captured. | RECONFIRM |
| DB-TC-026 | Transactions | Atomic rollback after failure | Subtract two iPhones; subtract one out-of-stock AirPods; rollback both. | Before rollback: 11/0; after rollback: 13/0. | 3819 reported; user confirmed all subsequent checks passed. | PASS |

Note: missing values and explicit NULL are distinct cases; the actual queries for 003/004 were not retained, so the provided SQL reproduces the intended missing-field checks. The original practice also contained corrected syntax mistakes (1064, 1136); these are not product defects.
