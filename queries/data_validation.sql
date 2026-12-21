USE shop_qa;

-- DB-TC-018: four orders with customer names.
SELECT c.name, o.id AS order_id, o.status, o.total_price
FROM customers AS c
INNER JOIN orders AS o ON c.id = o.customer_id
ORDER BY o.id;

-- DB-TC-019: customers without orders; 4 after constraint tests.
SELECT c.name
FROM customers AS c
LEFT JOIN orders AS o ON c.id = o.customer_id
WHERE o.id IS NULL
ORDER BY c.id;

-- DB-TC-020: expected 1550.00.
SELECT SUM(total_price) AS total_paid
FROM orders
WHERE status = 'paid';

-- DB-TC-021: stored and calculated totals; four equal pairs.
SELECT o.id AS order_id, o.total_price,
       SUM(p.price * i.quantity) AS calculated_total
FROM orders AS o
INNER JOIN order_items AS i ON o.id = i.order_id
INNER JOIN products AS p ON i.product_id = p.id
GROUP BY o.id, o.total_price
ORDER BY o.id;

-- DB-TC-022: discrepancies only; expected empty result.
SELECT o.id AS order_id, o.total_price,
       SUM(p.price * i.quantity) AS calculated_total
FROM orders AS o
INNER JOIN order_items AS i ON o.id = i.order_id
INNER JOIN products AS p ON i.product_id = p.id
GROUP BY o.id, o.total_price
HAVING total_price <> calculated_total;

-- Supplemental (not part of the 26 executed cases): detect empty orders
-- or mismatched totals. This still uses current catalog prices, not historical prices.
SELECT o.id AS order_id, o.total_price,
       COUNT(i.id) AS line_count,
       COALESCE(SUM(p.price * i.quantity), 0) AS calculated_total
FROM orders AS o
LEFT JOIN order_items AS i ON o.id = i.order_id
LEFT JOIN products AS p ON i.product_id = p.id
GROUP BY o.id, o.total_price
HAVING line_count = 0 OR total_price <> calculated_total;
