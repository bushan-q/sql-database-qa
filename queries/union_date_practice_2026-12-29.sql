-- SQL QA practice: 2026-12-29 (KST)
-- Topics: UNION / UNION ALL, derived tables, dates and elapsed time.
-- Reconstructed from 12 guided exercises, with syntax and logic corrections.
-- MySQL 8+: select a disposable local database and execute in one fresh session.
-- Only temporary fixtures are created; existing tables are not changed.

CREATE TEMPORARY TABLE qa29_online_orders (order_id INT NOT NULL);
CREATE TEMPORARY TABLE qa29_offline_orders (order_id INT NOT NULL);
INSERT INTO qa29_online_orders VALUES (101),(102),(103);
INSERT INTO qa29_offline_orders VALUES (103),(104),(105);

-- 01: All distinct order IDs. Expected: 101,102,103,104,105.
SELECT order_id FROM qa29_online_orders
UNION
SELECT order_id FROM qa29_offline_orders
ORDER BY order_id;

CREATE TEMPORARY TABLE qa29_online_payments (
    payment_id INT PRIMARY KEY, amount DECIMAL(10,2) NOT NULL
);
CREATE TEMPORARY TABLE qa29_offline_payments (
    payment_id INT PRIMARY KEY, amount DECIMAL(10,2) NOT NULL
);
INSERT INTO qa29_online_payments VALUES (1,500),(2,1000),(3,700);
INSERT INTO qa29_offline_payments VALUES (4,500),(5,800);

-- 02: Preserve all payment amounts. Expected multiset: 500,1000,700,500,800.
SELECT amount FROM qa29_online_payments
UNION ALL
SELECT amount FROM qa29_offline_payments;

-- 03: Tag each payment's source. Expected 5 rows, IDs 1 through 5,
-- Online for 1,2,3; Offline for 4,5.
SELECT payment_id, amount, 'Online' AS source FROM qa29_online_payments
UNION ALL
SELECT payment_id, amount, 'Offline' AS source FROM qa29_offline_payments
ORDER BY payment_id;

-- 04: Filter each branch and sort the combined result.
-- Expected: (2,1000,Online),(5,800,Offline),(3,700,Online).
SELECT payment_id, amount, 'Online' AS source
FROM qa29_online_payments WHERE amount >= 700
UNION ALL
SELECT payment_id, amount, 'Offline' AS source
FROM qa29_offline_payments WHERE amount >= 700
ORDER BY amount DESC;

-- 05: Duplicate order IDs across the combined data. Expected: (103,2).
-- Assumes each order ID identifies the same logical entity across systems.
SELECT order_id, COUNT(*) AS duplicate_count
FROM (
    SELECT order_id FROM qa29_online_orders
    UNION ALL
    SELECT order_id FROM qa29_offline_orders
) AS all_orders
GROUP BY order_id
HAVING COUNT(*) > 1;

-- 06: Overall payment count and sum. Expected: (5,3500).
SELECT COUNT(*) AS total_payments, SUM(amount) AS total_amount
FROM (
    SELECT amount FROM qa29_online_payments
    UNION ALL
    SELECT amount FROM qa29_offline_payments
) AS all_payments;

CREATE TEMPORARY TABLE qa29_delivery_duration (
    order_id INT PRIMARY KEY, created_at DATE NOT NULL, delivered_at DATE
);
INSERT INTO qa29_delivery_duration VALUES
    (101,'2026-12-20','2026-12-23'),
    (102,'2026-12-21','2026-12-27'),
    (103,'2026-12-25','2026-12-26'),
    (104,'2026-12-22',NULL);

-- 07: Delivery duration in calendar days. Expected: 3,6,1,NULL by ID.
SELECT order_id, DATEDIFF(delivered_at, created_at) AS delivery_days
FROM qa29_delivery_duration ORDER BY order_id;

-- 08: Deliveries taking more than three days. Expected: (102,6).
SELECT order_id, DATEDIFF(delivered_at, created_at) AS delivery_days
FROM qa29_delivery_duration
WHERE DATEDIFF(delivered_at, created_at) > 3 ORDER BY order_id;

CREATE TEMPORARY TABLE qa29_payment_duration (
    payment_id INT PRIMARY KEY, created_at DATETIME NOT NULL, completed_at DATETIME
);
INSERT INTO qa29_payment_duration VALUES
    (1,'2026-12-29 10:00:00','2026-12-29 10:00:05'),
    (2,'2026-12-29 10:10:00','2026-12-29 10:10:45'),
    (3,'2026-12-29 10:20:00','2026-12-29 10:20:12'),
    (4,'2026-12-29 10:30:00','2026-12-29 10:32:00');

-- 09: Payments taking longer than 30 seconds. Expected: (2,45),(4,120).
SELECT payment_id,
    TIMESTAMPDIFF(SECOND, created_at, completed_at) AS processing_seconds
FROM qa29_payment_duration
WHERE TIMESTAMPDIFF(SECOND, created_at, completed_at) > 30
ORDER BY payment_id;

CREATE TEMPORARY TABLE qa29_deadlines (
    order_id INT PRIMARY KEY, created_at DATE NOT NULL
);
INSERT INTO qa29_deadlines VALUES
    (101,'2026-12-20'),(102,'2026-12-25'),(103,'2026-12-29');

-- 10: Five-day delivery deadline. Expected dates: 2026-12-25, 2026-12-30, 2027-01-03.
SELECT order_id, DATE_ADD(created_at, INTERVAL 5 DAY) AS delivery_deadline
FROM qa29_deadlines ORDER BY order_id;

CREATE TEMPORARY TABLE qa29_delivery_status (
    order_id INT PRIMARY KEY, created_at DATE NOT NULL, delivered_at DATE
);
INSERT INTO qa29_delivery_status VALUES
    (101,'2026-12-20','2026-12-23'),
    (102,'2026-12-20','2026-12-27'),
    (103,'2026-12-20','2026-12-25'),
    (104,'2026-12-22',NULL);

-- 11: Classify delivery outcome; deadline is inclusive.
-- Expected: (101,2026-12-25,ON TIME),(102,2026-12-25,LATE),
--           (103,2026-12-25,ON TIME),(104,2026-12-27,PENDING).
-- Uncompleted orders are PENDING under this exercise, even if overdue.
SELECT order_id, DATE_ADD(created_at, INTERVAL 5 DAY) AS delivery_deadline,
    CASE
        WHEN delivered_at IS NULL THEN 'PENDING'
        WHEN delivered_at <= DATE_ADD(created_at, INTERVAL 5 DAY) THEN 'ON TIME'
        ELSE 'LATE'
    END AS delivery_status
FROM qa29_delivery_status ORDER BY order_id;

CREATE TEMPORARY TABLE qa29_recent_orders (
    order_id INT PRIMARY KEY, created_at DATE NOT NULL
);
INSERT INTO qa29_recent_orders VALUES
    (101,'2026-12-15'),(102,'2026-12-22'),(103,'2026-12-25'),
    (104,'2026-12-21'),(105,'2026-12-29');

-- 12: Date range including today and the date seven days earlier.
-- Fixed reference date makes the expected IDs (102,103,105) reproducible.
-- For a live report, replace @as_of in both places with CURDATE().
-- This inclusive DATE range spans eight calendar dates, as originally specified.
SET @as_of = CAST('2026-12-29' AS DATE);
SELECT order_id FROM qa29_recent_orders
WHERE created_at >= DATE_SUB(@as_of, INTERVAL 7 DAY)
  AND created_at <= @as_of
ORDER BY order_id;

-- MySQL notes:
-- DATEDIFF(end,start) ignores time-of-day, unlike TIMESTAMPDIFF(unit,start,end).
-- TIMESTAMPDIFF(SECOND,...) uses whole seconds; for subsecond SLA use finer units.
-- CURDATE() returns current date, NOW() current date and time in the session time zone.
-- DATE ranges with DATETIME columns need a suitable exclusive upper bound,
-- e.g. < DATE_ADD(CURDATE(), INTERVAL 1 DAY).
-- Temporary fixtures disappear when the session ends.
