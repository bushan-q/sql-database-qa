-- Practice: 2026-12-27 (KST). MySQL 8+, disposable local session.
-- Independent temporary fixture; no changes to the existing shop_qa tables.
-- Intentional defects model imported/legacy data without enforced business constraints.
-- Select a disposable local database before running. No production data.
-- Queries 01–10 return only violations; expected IDs refer to this fixture.
-- Exercise rules 06/07 (single payment) and 10 (split payments) are alternative policies.
CREATE TEMPORARY TABLE qa_customers (
  customer_id INT PRIMARY KEY, first_name VARCHAR(100),
  last_name VARCHAR(100), email VARCHAR(255)
);
CREATE TEMPORARY TABLE qa_orders (
  order_id INT PRIMARY KEY, customer_id INT,
  total_amount DECIMAL(10,2), status VARCHAR(20)
);
CREATE TEMPORARY TABLE qa_payments (
  payment_id INT PRIMARY KEY, order_id INT,
  amount DECIMAL(10,2), payment_status VARCHAR(20)
);
INSERT INTO qa_customers VALUES
  (1,'Sam','Lee','sam@example.test'),
  (2,'Alex','Kim','sam@example.test'),
  (3,'  ','Park','alex@example.test'),
  (4,'Jo',NULL,''),
  (5,'Mina','Lee','mina@example.test');
INSERT INTO qa_orders VALUES
  (101,1,100,'Completed'), (102,2,100,'Completed'),
  (103,3,100,'Completed'), (104,4,100,'Completed'),
  (105,1,100,'Cancelled'), (106,99,100,'Pending'),
  (107,2,0,'Completed'), (108,2,NULL,'Completed'),
  (109,2,-5,'Completed'), (110,5,100,'Unknown'),
  (111,5,100,NULL), (112,5,100,'Completed'),
  (113,5,100,'Completed');
INSERT INTO qa_payments VALUES
  (1,101,100,'Success'), (2,102,60,'Success'),
  (3,103,100,'Success'), (4,103,100,'Success'),
  (5,104,100,'Failed'), (6,105,100,'Success'),
  (7,112,60,'Success'), (8,112,40,'Success'),
  (9,113,90,'Failed'), (10,113,100,'Success');

-- 01 Orphan orders: 106.
SELECT o.order_id, o.customer_id, o.total_amount, o.status
FROM qa_orders o LEFT JOIN qa_customers c ON o.customer_id = c.customer_id
WHERE c.customer_id IS NULL;

-- 02 Duplicate non-null emails: sam@example.test (2).
SELECT email, COUNT(email) AS duplicate_count
FROM qa_customers GROUP BY email HAVING COUNT(email) > 1;

-- 03 Nonpositive/missing completed order totals: 107,108,109.
SELECT order_id, customer_id, total_amount, status FROM qa_orders
WHERE status = 'Completed' AND (total_amount <= 0 OR total_amount IS NULL);

-- 04 Unsupported/missing order statuses: 110,111.
SELECT order_id, status FROM qa_orders
WHERE status NOT IN ('Pending','Processing','Completed','Cancelled')
   OR status IS NULL;

-- 05 Missing/blank mandatory customer fields: 3,4.
SELECT customer_id, first_name, last_name, email FROM qa_customers
WHERE first_name IS NULL OR TRIM(first_name) = ''
   OR last_name IS NULL OR TRIM(last_name) = ''
   OR email IS NULL OR TRIM(email) = '';

-- 06 Single-payment policy: mismatching successful payment amount: 102,112 (twice).
-- Under a split-payment policy use query 10 instead.
SELECT o.order_id, o.total_amount, p.amount, p.payment_status
FROM qa_orders o JOIN qa_payments p ON o.order_id = p.order_id
WHERE p.payment_status = 'Success' AND p.amount <> o.total_amount;

-- 07 Single-payment policy: multiple successes: 103 (200),112 (100).
SELECT order_id, COUNT(payment_id) AS payment_count, SUM(amount) AS total_paid
FROM qa_payments WHERE payment_status = 'Success'
GROUP BY order_id HAVING COUNT(payment_id) > 1;

-- 08 Completed orders with no successful payment: 104,107,108,109.
SELECT o.order_id, o.customer_id, o.total_amount, o.status FROM qa_orders o
WHERE o.status = 'Completed' AND NOT EXISTS (
  SELECT 1 FROM qa_payments p
  WHERE p.order_id = o.order_id AND p.payment_status = 'Success'
);

-- 09 Cancelled orders with a successful payment: 105.
-- Exercise assumes no refund/reversal policy; real systems need refund checks.
SELECT o.order_id, o.customer_id, o.total_amount, o.status FROM qa_orders o
WHERE o.status = 'Cancelled' AND EXISTS (
  SELECT 1 FROM qa_payments p
  WHERE p.order_id = o.order_id AND p.payment_status = 'Success'
);

-- 10 Split-payment policy: completed orders with mismatching total paid: 102,103.
-- Orders without successful payments are checked by 08; NULL totals by 03.
SELECT o.order_id, o.total_amount, SUM(p.amount) AS total_paid
FROM qa_orders o JOIN qa_payments p ON o.order_id = p.order_id
WHERE o.status = 'Completed' AND p.payment_status = 'Success'
GROUP BY o.order_id, o.total_amount
HAVING SUM(p.amount) <> o.total_amount;

-- Temporary tables disappear when the connection closes.
