-- SQL QA practice: 2026-12-31 (KST)
-- Reconstructed from guided exercises; corrected syntax and deterministic display order.
-- MySQL 8+, disposable local database, fresh session. Temporary fixtures only.
-- Expected outputs are documented; no production tables are modified.

CREATE TEMPORARY TABLE qa31_orders (
    order_id INT PRIMARY KEY, total_amount DECIMAL(10,2) NOT NULL,
    status VARCHAR(20) NOT NULL
);
INSERT INTO qa31_orders VALUES
    (101,1000,'Completed'),(102,300,'Pending'),(103,700,'Completed'),
    (104,200,'Cancelled'),(105,500,'Pending');

-- CTE 01: large orders. Expected (101,1000),(103,700),(105,500).
WITH large_orders AS (
    SELECT * FROM qa31_orders WHERE total_amount >= 500
)
SELECT order_id,total_amount FROM large_orders ORDER BY total_amount DESC;

-- CTE 02: completed order statistics. Expected (2,1700,850).
WITH completed_orders AS (
    SELECT * FROM qa31_orders WHERE status = 'Completed'
)
SELECT COUNT(*) AS total_orders,SUM(total_amount) AS total_revenue,
       AVG(total_amount) AS avg_amount FROM completed_orders;

-- CTE 03: customers spending more than the average customer total.
-- Inline fixture avoids MySQL's restrictions on reopening temporary tables.
-- Expected (1,1500),(3,2000); average customer total = 1100.
WITH order_fixture AS (
    SELECT 101 AS order_id,1 AS customer_id,1000 AS total_amount
    UNION ALL SELECT 102,1,500
    UNION ALL SELECT 103,2,300
    UNION ALL SELECT 104,2,200
    UNION ALL SELECT 105,3,2000
    UNION ALL SELECT 106,4,400
),
customer_totals AS (
    SELECT customer_id,SUM(total_amount) AS total_spent
    FROM order_fixture GROUP BY customer_id
)
SELECT customer_id,total_spent FROM customer_totals
WHERE total_spent > (SELECT AVG(total_spent) FROM customer_totals)
ORDER BY customer_id;

CREATE TEMPORARY TABLE qa31_reconcile_orders (
    order_id INT PRIMARY KEY,total_amount DECIMAL(10,2) NOT NULL,
    status VARCHAR(20) NOT NULL
);
CREATE TEMPORARY TABLE qa31_reconcile_payments (
    payment_id INT PRIMARY KEY,order_id INT,amount DECIMAL(10,2) NOT NULL,
    status VARCHAR(20) NOT NULL
);
INSERT INTO qa31_reconcile_orders VALUES
    (101,1000,'Completed'),(102,500,'Completed'),(103,700,'Pending'),(104,300,'Completed');
INSERT INTO qa31_reconcile_payments VALUES
    (1,101,1000,'Success'),(2,102,400,'Success'),(3,103,700,'Success'),(4,104,300,'Failed');

-- CTE 04: multiple CTEs, LEFT JOIN, COALESCE and CASE.
-- Fixture has at most one successful payment per order.
-- Expected: (101,1000,1000,PASS),(102,500,400,FAIL),(104,300,0,FAIL).
WITH completed_orders AS (
    SELECT * FROM qa31_reconcile_orders WHERE status = 'Completed'
),
successful_payments AS (
    SELECT * FROM qa31_reconcile_payments WHERE status = 'Success'
)
SELECT c.order_id,c.total_amount,COALESCE(p.amount,0) AS paid_amount,
       CASE WHEN c.total_amount = COALESCE(p.amount,0) THEN 'PASS'
            ELSE 'FAIL' END AS test_result
FROM completed_orders c LEFT JOIN successful_payments p ON c.order_id=p.order_id
ORDER BY c.order_id;

CREATE TEMPORARY TABLE qa31_split_orders (order_id INT PRIMARY KEY,total_amount DECIMAL(10,2) NOT NULL);
CREATE TEMPORARY TABLE qa31_split_payments (
    payment_id INT PRIMARY KEY,order_id INT,amount DECIMAL(10,2) NOT NULL,status VARCHAR(20) NOT NULL
);
INSERT INTO qa31_split_orders VALUES (101,1000),(102,500),(103,700);
INSERT INTO qa31_split_payments VALUES
    (1,101,600,'Success'),(2,101,400,'Success'),(3,102,300,'Success'),(4,102,200,'Failed');

-- CTE 05: reconcile multiple successful payments per order.
-- Expected: (101,1000,1000,PASS),(102,500,300,FAIL),(103,700,0,FAIL).
WITH payment_totals AS (
    SELECT order_id,SUM(amount) AS paid_amount
    FROM qa31_split_payments WHERE status='Success' GROUP BY order_id
)
SELECT o.order_id,o.total_amount,COALESCE(p.paid_amount,0) AS paid_amount,
       CASE WHEN o.total_amount=COALESCE(p.paid_amount,0) THEN 'PASS'
            ELSE 'FAIL' END AS test_result
FROM qa31_split_orders o LEFT JOIN payment_totals p ON o.order_id=p.order_id
ORDER BY o.order_id;

-- Window 01: overall average and count without collapsing rows.
-- All rows: avg_amount=540, total_orders=5.
SELECT order_id,total_amount,AVG(total_amount) OVER() AS avg_amount,
       COUNT(*) OVER() AS total_orders FROM qa31_orders ORDER BY order_id;

CREATE TEMPORARY TABLE qa31_customer_orders (
    order_id INT PRIMARY KEY,customer_id INT NOT NULL,total_amount DECIMAL(10,2) NOT NULL
);
INSERT INTO qa31_customer_orders VALUES (101,1,1000),(102,1,500),(103,2,300),(104,2,700),(105,3,2000);

-- Window 02: per-customer totals and counts: (1500,2),(1000,2),(2000,1).
SELECT order_id,customer_id,total_amount,
       SUM(total_amount) OVER(PARTITION BY customer_id) AS customer_total,
       COUNT(*) OVER(PARTITION BY customer_id) AS customer_orders
FROM qa31_customer_orders ORDER BY order_id;

-- Window 03: rank orders within each customer; tie-break by order_id.
SELECT order_id,customer_id,total_amount,
       ROW_NUMBER() OVER(PARTITION BY customer_id ORDER BY total_amount DESC,order_id) AS order_rank
FROM qa31_customer_orders ORDER BY customer_id,order_rank;

-- Window 04: most expensive order per customer. Expected IDs 101,104,105.
WITH ranked_orders AS (
    SELECT order_id,customer_id,total_amount,
           ROW_NUMBER() OVER(PARTITION BY customer_id ORDER BY total_amount DESC,order_id) AS order_rank
    FROM qa31_customer_orders
)
SELECT order_id,customer_id,total_amount FROM ranked_orders
WHERE order_rank=1 ORDER BY customer_id;

CREATE TEMPORARY TABLE qa31_duplicate_payments (payment_id INT PRIMARY KEY,transaction_id VARCHAR(20),amount DECIMAL(10,2));
INSERT INTO qa31_duplicate_payments VALUES
    (1,'TX100',500),(2,'TX101',700),(3,'TX100',500),(4,'TX102',300),(5,'TX101',700),(6,'TX100',500);

-- Window 05: repeated transaction IDs, keeping first record. Expected IDs 3,5,6.
WITH ranked_payments AS (
    SELECT payment_id,transaction_id,amount,
           ROW_NUMBER() OVER(PARTITION BY transaction_id ORDER BY payment_id) AS repeat_number
    FROM qa31_duplicate_payments
)
SELECT payment_id,transaction_id,amount FROM ranked_payments
WHERE repeat_number>1 ORDER BY payment_id;

CREATE TEMPORARY TABLE qa31_rank_orders (order_id INT PRIMARY KEY,total_amount DECIMAL(10,2));
INSERT INTO qa31_rank_orders VALUES (101,1000),(102,1000),(103,700),(104,500),(105,500);

-- Window 06: compare ranking methods; ties share RANK and DENSE_RANK.
-- Expected ranks (1,1,1),(2,1,1),(3,3,2),(4,4,3),(5,4,3).
SELECT order_id,total_amount,
       ROW_NUMBER() OVER(ORDER BY total_amount DESC,order_id) AS row_num,
       RANK() OVER(ORDER BY total_amount DESC) AS order_rank,
       DENSE_RANK() OVER(ORDER BY total_amount DESC) AS dense_rank_num
FROM qa31_rank_orders ORDER BY total_amount DESC,order_id;

CREATE TEMPORARY TABLE qa31_payments (payment_id INT PRIMARY KEY,amount DECIMAL(10,2));
INSERT INTO qa31_payments VALUES (1,500),(2,700),(3,300),(4,900);

-- Window 07: previous and next payment amounts.
SELECT payment_id,amount,LAG(amount) OVER(ORDER BY payment_id) AS previous_amount,
       LEAD(amount) OVER(ORDER BY payment_id) AS next_amount
FROM qa31_payments ORDER BY payment_id;

-- Window 08: changes versus previous payment. Expected NULL,200,-400,600.
SELECT payment_id,amount,LAG(amount) OVER(ORDER BY payment_id) AS previous_amount,
       amount-LAG(amount) OVER(ORDER BY payment_id) AS difference
FROM qa31_payments ORDER BY payment_id;

-- Window 09: running total. Expected 500,1200,1500,2400.
SELECT payment_id,amount,
       SUM(amount) OVER(ORDER BY payment_id ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_total
FROM qa31_payments ORDER BY payment_id;

CREATE TEMPORARY TABLE qa31_running_orders (
    order_id INT PRIMARY KEY,customer_id INT NOT NULL,total_amount DECIMAL(10,2) NOT NULL
);
INSERT INTO qa31_running_orders VALUES (101,1,500),(102,1,300),(103,2,700),(104,1,200),(105,2,400);

-- Window 10: running total per customer. Expected 500,800,700,1000,1100 by ID.
SELECT order_id,customer_id,total_amount,
       SUM(total_amount) OVER(PARTITION BY customer_id ORDER BY order_id
           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_total
FROM qa31_running_orders ORDER BY order_id;

-- All fixtures are temporary and disappear at session end.
-- Window ORDER BY determines computation; outer ORDER BY determines output order.
-- Explicit ROWS frames and unique tie-breakers make running sums and row numbers deterministic.
