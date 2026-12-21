-- Run each case separately in the same interactive MySQL session.
-- Error messages may vary with server settings. Strict SQL mode is assumed.
-- These tests intentionally insert test records; use a fresh fixture.
USE shop_qa;

-- DB-TC-001: positive; generated id and timestamp.
INSERT INTO customers (name, email) VALUES ('David', 'david@example.com');
SELECT id, name, email, created_at FROM customers WHERE email = 'david@example.com';

-- DB-TC-002: duplicate email; expected rejection.
INSERT INTO customers (name, email) VALUES ('Duplicate User', 'david@example.com');

-- DB-TC-003: missing name; expected rejection (strict mode).
INSERT INTO customers (email) VALUES ('missing-name@example.com');

-- DB-TC-004: missing email; expected rejection (strict mode).
INSERT INTO customers (name) VALUES ('Missing Email User');

-- DB-TC-005: email format not constrained in this schema; accepted.
INSERT INTO customers (name, email) VALUES ('Test User1', 'abc');
SELECT name, email FROM customers WHERE email = 'abc';

-- DB-TC-006: valid price and stock.
INSERT INTO products (name, price, stock) VALUES ('QA Test 006', 100, 10);
-- DB-TC-007: lower price boundary (invalid); error 3819.
INSERT INTO products (name, price, stock) VALUES ('QA Test 007.1', -0.01, 10);
-- DB-TC-008: zero price (valid).
INSERT INTO products (name, price, stock) VALUES ('QA Test 008', 0, 10);
-- DB-TC-009: just above zero (valid; original execution used name QA Test 007).
INSERT INTO products (name, price, stock) VALUES ('QA Test 007', 0.01, 10);
-- DB-TC-010: negative stock; error 3819.
INSERT INTO products (name, price, stock) VALUES ('QA Test 10', 100, -1);
-- DB-TC-011: zero stock.
INSERT INTO products (name, price, stock) VALUES ('QA Test 11', 100, 0);
-- DB-TC-012: one item in stock.
INSERT INTO products (name, price, stock) VALUES ('QA Test 12', 100, 1);
-- DB-TC-013: default stock.
INSERT INTO products (name, price) VALUES ('QA Test 013', 100);
SELECT name, price, stock FROM products WHERE name = 'QA Test 013';

-- DB-TC-014: invalid customer; expected 1452.
INSERT INTO orders (customer_id, status, total_price) VALUES (99999, 'pending', 100);
-- DB-TC-015: invalid order; expected 1452.
INSERT INTO order_items (order_id, product_id, quantity) VALUES (99999, 1, 1);
-- DB-TC-016: invalid product; expected 1452.
INSERT INTO order_items (order_id, product_id, quantity) VALUES (1, 99999, 1);
-- DB-TC-017: protected parent; expected 1451. Rollback is a safety measure.
START TRANSACTION;
DELETE FROM customers WHERE id = 1;
ROLLBACK;
