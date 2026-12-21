-- Execute statement-by-statement in one interactive MySQL session.
-- Start from seed data with order #1 total 850 and iPhone stock 15.
USE shop_qa;

-- DB-TC-023: inject an inconsistency, detect it, then revert.
START TRANSACTION;
UPDATE orders SET total_price = 900 WHERE id = 1;
SELECT o.id AS order_id, o.total_price,
       SUM(p.price * i.quantity) AS calculated_total
FROM orders AS o
JOIN order_items AS i ON o.id = i.order_id
JOIN products AS p ON i.product_id = p.id
GROUP BY o.id, o.total_price
HAVING total_price <> calculated_total;
-- Expected: 1 | 900.00 | 850.00
ROLLBACK;
SELECT id, total_price FROM orders WHERE id = 1;
-- Expected: 850.00

-- DB-TC-024: COMMIT. Run once; changes are intentionally permanent in this fixture.
SELECT id, stock FROM products WHERE id = 1;
START TRANSACTION;
UPDATE products SET stock = stock - 2 WHERE id = 1;
SELECT id, stock FROM products WHERE id = 1;
COMMIT;
SELECT id, stock FROM products WHERE id = 1;
-- Expected: 13 after commit.

-- DB-TC-025: invalid stock reduction; expected 3819.
START TRANSACTION;
UPDATE products SET stock = stock - 14 WHERE id = 1;
ROLLBACK;
SELECT id, stock FROM products WHERE id = 1;
-- Expected: 13.

-- DB-TC-026: successful first update, failed second update, explicit rollback.
SELECT id, name, stock FROM products WHERE id IN (1,3);
START TRANSACTION;
UPDATE products SET stock = stock - 2 WHERE id = 1;
UPDATE products SET stock = stock - 1 WHERE id = 3;
-- Expected 3819. Do NOT commit after the failed statement.
SELECT id, name, stock FROM products WHERE id IN (1,3);
-- Expected: 11 and 0.
ROLLBACK;
SELECT id, name, stock FROM products WHERE id IN (1,3);
-- Expected: 13 and 0.
