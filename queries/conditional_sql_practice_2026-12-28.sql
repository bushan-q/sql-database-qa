-- SQL QA practice: 2026-12-28 (KST)
-- Topics: CASE WHEN, conditional aggregation, COALESCE, NULLIF, LEFT JOIN.
-- Nine exercises reconstructed from interactive learning and corrected where needed.
-- MySQL 8+: select a disposable local database and run in one fresh session.
-- Only temporary tables are created; existing shop_qa tables are not modified.
-- Expected rows are listed below in output-column order. Amounts are DECIMAL.
-- This is a learning fixture, not evidence of production testing.

-- 01: Classify order value. The first matching CASE branch wins.
CREATE TEMPORARY TABLE qa28_categories (
    order_id INT PRIMARY KEY, customer_id INT, total_amount DECIMAL(10,2) NOT NULL, status VARCHAR(20)
);
INSERT INTO qa28_categories VALUES
    (101,1,1500,'Completed'), (102,2,300,'Pending'),
    (103,1,700,'Cancelled'), (104,3,2000,'Completed'), (105,2,500,'Completed');
-- Expected: (101,1500,High), (102,300,Low), (103,700,Medium),
--           (104,2000,High), (105,500,Medium).
SELECT order_id, total_amount,
    CASE
        WHEN total_amount >= 1000 THEN 'High'
        WHEN total_amount >= 500 AND total_amount < 1000 THEN 'Medium'
        ELSE 'Low'
    END AS order_category
FROM qa28_categories ORDER BY order_id;

-- 02: Validate mandatory positive totals regardless of order status.
CREATE TEMPORARY TABLE qa28_validation (
    order_id INT PRIMARY KEY, total_amount DECIMAL(10,2), status VARCHAR(20)
);
INSERT INTO qa28_validation VALUES
    (101,1000,'Completed'), (102,0,'Completed'), (103,-500,'Pending'),
    (104,NULL,'Completed'), (105,700,'Cancelled');
-- Expected: PASS,FAIL,FAIL,FAIL,PASS for order IDs 101–105.
SELECT order_id, total_amount, status,
    CASE
        WHEN total_amount > 0 AND total_amount IS NOT NULL THEN 'PASS'
        ELSE 'FAIL'
    END AS test_result
FROM qa28_validation ORDER BY order_id;

-- 03: Validate single-payment amounts, retaining orders without payments.
CREATE TEMPORARY TABLE qa28_orders_match (
    order_id INT PRIMARY KEY, total_amount DECIMAL(10,2) NOT NULL
);
CREATE TEMPORARY TABLE qa28_payments_match (
    payment_id INT PRIMARY KEY, order_id INT UNIQUE NOT NULL, amount DECIMAL(10,2) NOT NULL
);
INSERT INTO qa28_orders_match VALUES (101,1000),(102,500),(103,700),(104,300);
INSERT INTO qa28_payments_match VALUES (1,101,1000),(2,102,400),(3,103,800);
-- Expected: (101,1000,1000,PASS), (102,500,400,FAIL),
--           (103,700,800,FAIL), (104,300,NULL,MISSING).
SELECT o.order_id, o.total_amount, p.amount,
    CASE
        WHEN p.payment_id IS NULL THEN 'MISSING'
        WHEN o.total_amount = p.amount THEN 'PASS'
        ELSE 'FAIL'
    END AS test_result
FROM qa28_orders_match o
LEFT JOIN qa28_payments_match p ON o.order_id = p.order_id
ORDER BY o.order_id;

-- 04–05: Conditional aggregation over all statuses.
CREATE TEMPORARY TABLE qa28_status_totals (
    order_id INT PRIMARY KEY, total_amount DECIMAL(10,2) NOT NULL, status VARCHAR(20)
);
INSERT INTO qa28_status_totals VALUES
    (101,1000,'Completed'),(102,500,'Pending'),(103,700,'Cancelled'),
    (104,300,'Completed'),(105,900,'Completed'),(106,200,'Pending');

-- 04: Count all orders and each status. Expected: (6,3,2,1).
SELECT COUNT(*) AS total_orders,
    SUM(CASE WHEN status = 'Completed' THEN 1 ELSE 0 END) AS completed_orders,
    SUM(CASE WHEN status = 'Pending' THEN 1 ELSE 0 END) AS pending_orders,
    SUM(CASE WHEN status = 'Cancelled' THEN 1 ELSE 0 END) AS cancelled_orders
FROM qa28_status_totals;

-- 05: Sum order values by status. Expected: (3600,2200,700,700).
-- Amounts include cancelled/pending orders by task definition; these are
-- order values, not recognized revenue. Keep the original exercise aliases.
SELECT SUM(total_amount) AS total_revenue,
    SUM(CASE WHEN status = 'Completed' THEN total_amount ELSE 0 END) AS completed_revenue,
    SUM(CASE WHEN status = 'Pending' THEN total_amount ELSE 0 END) AS pending_revenue,
    SUM(CASE WHEN status = 'Cancelled' THEN total_amount ELSE 0 END) AS cancelled_revenue
FROM qa28_status_totals;

-- 06: Missing discount means zero under this exercise's business rule.
CREATE TEMPORARY TABLE qa28_discounts (
    order_id INT PRIMARY KEY, total_amount DECIMAL(10,2) NOT NULL, discount DECIMAL(10,2)
);
INSERT INTO qa28_discounts VALUES (101,1000,100),(102,500,NULL),(103,700,200),(104,300,NULL);
-- Expected final prices for IDs 101–104: 900,500,500,300.
SELECT order_id, total_amount, discount,
    total_amount - COALESCE(discount, 0) AS final_price
FROM qa28_discounts ORDER BY order_id;

-- 07: Calculate paid amount and outstanding amount (single-payment model).
CREATE TEMPORARY TABLE qa28_orders_balance (
    order_id INT PRIMARY KEY, total_amount DECIMAL(10,2) NOT NULL
);
CREATE TEMPORARY TABLE qa28_payments_balance (
    order_id INT PRIMARY KEY, amount DECIMAL(10,2) NOT NULL
);
INSERT INTO qa28_orders_balance VALUES (101,1000),(102,500),(103,700);
INSERT INTO qa28_payments_balance VALUES (101,1000),(102,200);
-- Expected: (101,1000,1000,0), (102,500,200,300), (103,700,0,700).
SELECT o.order_id, o.total_amount,
    COALESCE(p.amount, 0) AS paid_amount,
    o.total_amount - COALESCE(p.amount, 0) AS remaining_amount
FROM qa28_orders_balance o
LEFT JOIN qa28_payments_balance p ON o.order_id = p.order_id
ORDER BY o.order_id;

-- 08: Calculate unit price without dividing by zero.
CREATE TEMPORARY TABLE qa28_items (
    item_id INT PRIMARY KEY, total_amount DECIMAL(10,2) NOT NULL, quantity INT
);
INSERT INTO qa28_items VALUES (1,1000,5),(2,600,3),(3,500,0),(4,800,2),(5,300,NULL);
-- Expected unit prices for IDs 1–5: 200,200,NULL,400,NULL.
SELECT item_id, total_amount, quantity,
    total_amount / NULLIF(quantity, 0) AS unit_price
FROM qa28_items ORDER BY item_id;

-- 09: Classify single-payment reconciliation outcomes.
CREATE TEMPORARY TABLE qa28_orders_final (
    order_id INT PRIMARY KEY, total_amount DECIMAL(10,2) NOT NULL
);
CREATE TEMPORARY TABLE qa28_payments_final (
    order_id INT PRIMARY KEY, amount DECIMAL(10,2) NOT NULL
);
INSERT INTO qa28_orders_final VALUES (101,1000),(102,500),(103,700),(104,300);
INSERT INTO qa28_payments_final VALUES (101,1000),(102,200),(103,900);
-- Expected: (101,1000,1000,PAID), (102,500,200,UNDERPAID),
--           (103,700,900,OVERPAID), (104,300,0,UNPAID).
-- Check missing payment first; otherwise COALESCE may wrongly classify it
-- as UNDERPAID or even PAID for a zero-total order.
SELECT o.order_id, o.total_amount, COALESCE(p.amount, 0) AS paid_amount,
    CASE
        WHEN p.order_id IS NULL THEN 'UNPAID'
        WHEN o.total_amount = p.amount THEN 'PAID'
        WHEN o.total_amount > p.amount THEN 'UNDERPAID'
        WHEN o.total_amount < p.amount THEN 'OVERPAID'
    END AS payment_result
FROM qa28_orders_final o
LEFT JOIN qa28_payments_final p ON o.order_id = p.order_id
ORDER BY o.order_id;

-- Scope: single payment per order, non-NULL totals except exercise 02,
-- non-NULL recorded payment amounts; split payments need a separate aggregation.
-- NULL/invalid monetary fields should not silently be treated as valid.
-- Temporary tables disappear when the session ends.
