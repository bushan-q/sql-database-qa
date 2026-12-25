-- Supplemental read-only SQL interview practice, 25–26 Dec 2026 (KST).
-- Adapted from the conceptual exercise schema to this repository's shop_qa schema.
-- Expected results below refer to the pristine seed_data.sql fixture, not later tests.
-- Reviewed during practice; this adapted script has not been executed on MySQL.
USE shop_qa;

-- 01: Orders without a matching customer. Expected: 0 rows with enforced FK.
SELECT o.id AS order_id, o.customer_id, o.total_price, o.status
FROM orders AS o LEFT JOIN customers AS c ON c.id = o.customer_id
WHERE c.id IS NULL;

-- 02: Customers without orders. Expected: customer IDs 4 and 5.
SELECT c.id AS customer_id, c.name, c.email
FROM customers AS c LEFT JOIN orders AS o ON c.id = o.customer_id
WHERE o.id IS NULL ORDER BY c.id;

-- 03: Customers with more than three orders. Expected: 0 rows.
SELECT c.id AS customer_id, c.name, COUNT(o.id) AS order_count
FROM customers AS c JOIN orders AS o ON c.id = o.customer_id
GROUP BY c.id, c.name HAVING COUNT(o.id) > 3
ORDER BY order_count DESC, c.id;

-- 04: Customers with total order value > 1000 (all statuses, not actual spending).
-- Expected: IDs 2 (1200), 1 (1100). Cancelled orders are included by task definition.
SELECT c.id AS customer_id, c.name, SUM(o.total_price) AS total_order_value
FROM customers AS c JOIN orders AS o ON c.id = o.customer_id
GROUP BY c.id, c.name HAVING SUM(o.total_price) > 1000
ORDER BY total_order_value DESC, c.id;

-- 05: Orders above average value (750). Expected: order IDs 1 and 2.
SELECT id AS order_id, customer_id, total_price, status FROM orders
WHERE total_price > (SELECT AVG(total_price) FROM orders)
ORDER BY id;

-- 06: Paid orders below the overall average. Expected: order ID 4.
SELECT id AS order_id, customer_id, total_price, status FROM orders
WHERE total_price < (SELECT AVG(total_price) FROM orders)
  AND status = 'paid' ORDER BY id;

-- 07: Customers with at least one cancelled order. Expected: ID 1.
SELECT id AS customer_id, name, email FROM customers
WHERE id IN (SELECT customer_id FROM orders WHERE status = 'cancelled')
ORDER BY id;

-- 08: Customers with at least one paid order > 500. Expected: IDs 1 and 3.
SELECT id AS customer_id, name, email FROM customers
WHERE id IN (SELECT customer_id FROM orders
             WHERE status = 'paid' AND total_price > 500)
ORDER BY id;

-- 09: Duplicate non-NULL emails. Expected: 0 rows (UNIQUE NOT NULL constraint).
SELECT email, COUNT(*) AS duplicate_count FROM customers
WHERE email IS NOT NULL GROUP BY email HAVING COUNT(*) > 1;

-- 10: Paid orders with invalid nonpositive or missing value.
-- Expected: 0 rows. Zero is permitted by the schema but violates this exercise rule.
SELECT id AS order_id, customer_id, total_price, status FROM orders
WHERE status = 'paid' AND (total_price <= 0 OR total_price IS NULL)
ORDER BY id;
