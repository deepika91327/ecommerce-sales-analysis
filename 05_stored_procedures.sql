-- Stored procedures (MySQL 8.0+) | run after 03_views_and_indexes.sql
USE ecommerce_db;

DROP PROCEDURE IF EXISTS sp_customer_summary;
DROP PROCEDURE IF EXISTS sp_monthly_sales;

DELIMITER //

-- Orders, spend and last order date for one customer
CREATE PROCEDURE sp_customer_summary(IN p_customer_id INT)
BEGIN
    SELECT c.customer_id,
           c.full_name,
           COUNT(t.order_id)                    AS orders,
           COALESCE(ROUND(SUM(t.order_value), 2), 0) AS total_spent,
           MAX(t.order_date)                    AS last_order_date
    FROM customers c
    LEFT JOIN v_order_totals t ON t.customer_id = c.customer_id
    WHERE c.customer_id = p_customer_id
    GROUP BY c.customer_id, c.full_name;
END //

-- Revenue and orders for each month of a given year
CREATE PROCEDURE sp_monthly_sales(IN p_year INT)
BEGIN
    SELECT MONTH(order_date)            AS month_number,
           ROUND(SUM(order_value), 2)   AS revenue,
           COUNT(*)                     AS orders
    FROM v_order_totals
    WHERE YEAR(order_date) = p_year
    GROUP BY MONTH(order_date)
    ORDER BY month_number;
END //

DELIMITER ;

-- Try them:
-- CALL sp_customer_summary(1);
-- CALL sp_monthly_sales(2026);
