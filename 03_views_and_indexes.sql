-- Views and indexes | run after 02_sample_data.sql
USE ecommerce_db;

-- One row per sold item. Cancelled and returned orders are excluded,
-- so every revenue query uses the same definition of "revenue".
DROP VIEW IF EXISTS v_sales_lines;
CREATE VIEW v_sales_lines AS
SELECT
    o.order_id,
    o.order_date,
    o.customer_id,
    p.product_id,
    p.product_name,
    p.category,
    oi.quantity,
    ROUND(oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100), 2) AS revenue,
    ROUND(oi.quantity * p.cost_price, 2)                                AS cost
FROM orders o
JOIN order_items oi ON oi.order_id   = o.order_id
JOIN products    p  ON p.product_id  = oi.product_id
WHERE o.status IN ('Shipped', 'Delivered');

-- One row per valid order with its total value.
DROP VIEW IF EXISTS v_order_totals;
CREATE VIEW v_order_totals AS
SELECT order_id, customer_id, order_date,
       SUM(revenue)  AS order_value,
       SUM(quantity) AS units
FROM v_sales_lines
GROUP BY order_id, customer_id, order_date;

-- Indexes on the columns used for joins and date filters.
CREATE INDEX idx_orders_customer   ON orders(customer_id);
CREATE INDEX idx_orders_date       ON orders(order_date);
CREATE INDEX idx_items_order       ON order_items(order_id);
CREATE INDEX idx_items_product     ON order_items(product_id);
CREATE INDEX idx_payments_order    ON payments(order_id);

-- Check an index is used (MySQL):
-- EXPLAIN SELECT * FROM orders WHERE customer_id = 1;
