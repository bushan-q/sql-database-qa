-- Apply once after schema.sql to an empty database.
USE shop_qa;
START TRANSACTION;

INSERT INTO customers (id, name, email) VALUES
    (1, 'Rushan', 'rushan@example.com'),
    (2, 'Alex', 'alex@example.com'),
    (3, 'John', 'john@example.com'),
    (4, 'Emma', 'emma@example.com'),
    (5, 'Maria', 'maria@example.com');

INSERT INTO products (id, name, price, stock) VALUES
    (1, 'IPHONE 16', 800, 15),
    (2, 'MacBook Air', 1200, 5),
    (3, 'AirPods', 150, 0),
    (4, 'Samsung Galaxy', 700, 20),
    (5, 'Monitor', 250, 1),
    (6, 'USB Cable', 10, 50);

INSERT INTO orders (id, customer_id, status, total_price) VALUES
    (1, 1, 'paid', 850),
    (2, 2, DEFAULT, 1200),
    (3, 1, 'cancelled', 250),
    (4, 3, 'paid', 700);

INSERT INTO order_items (order_id, product_id, quantity) VALUES
    (1, 1, 1),
    (1, 6, 5),
    (2, 2, 1),
    (3, 5, 1),
    (4, 4, 1);

COMMIT;
