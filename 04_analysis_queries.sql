-- E-commerce Sales Analysis | 20 business queries (MySQL 8.0+)
-- Revenue = shipped + delivered orders only (see v_sales_lines).
USE ecommerce_db;

-- Q1. Headline numbers: revenue, orders, average order value
SELECT ROUND(SUM(order_value), 2)       AS total_revenue,
       COUNT(*)                         AS total_orders,
       ROUND(AVG(order_value), 2)       AS avg_order_value
FROM v_order_totals;

-- Q2. Monthly revenue and order count
SELECT DATE_FORMAT(order_date, '%Y-%m') AS month,
       ROUND(SUM(order_value), 2)       AS revenue,
       COUNT(*)                         AS orders
FROM v_order_totals
GROUP BY DATE_FORMAT(order_date, '%Y-%m')
ORDER BY month;

-- Q3. Top 10 customers by lifetime revenue
SELECT c.customer_id, c.full_name, c.city,
       COUNT(t.order_id)             AS orders,
       ROUND(SUM(t.order_value), 2)  AS lifetime_value
FROM customers c
JOIN v_order_totals t ON t.customer_id = c.customer_id
GROUP BY c.customer_id, c.full_name, c.city
ORDER BY lifetime_value DESC
LIMIT 10;

-- Q4. Best-selling products by units sold
SELECT product_name, category,
       SUM(quantity)  AS units_sold,
       SUM(revenue)   AS revenue
FROM v_sales_lines
GROUP BY product_id, product_name, category
ORDER BY units_sold DESC, revenue DESC
LIMIT 10;

-- Q5. Revenue, profit and margin by category
SELECT category,
       ROUND(SUM(revenue), 2)                                  AS revenue,
       ROUND(SUM(revenue - cost), 2)                           AS profit,
       ROUND(100 * SUM(revenue - cost) / SUM(revenue), 1)      AS margin_pct
FROM v_sales_lines
GROUP BY category
ORDER BY profit DESC;

-- Q6. Revenue by state
SELECT c.state,
       COUNT(DISTINCT t.order_id)   AS orders,
       ROUND(SUM(t.order_value), 2) AS revenue
FROM v_order_totals t
JOIN customers c ON c.customer_id = t.customer_id
GROUP BY c.state
ORDER BY revenue DESC;

-- Q7. Repeat vs one-time customers (CTE)
WITH orders_per_customer AS (
    SELECT customer_id, COUNT(*) AS n_orders
    FROM v_order_totals
    GROUP BY customer_id
)
SELECT CASE WHEN n_orders = 1 THEN 'One-time' ELSE 'Repeat' END AS customer_type,
       COUNT(*) AS customers,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_customers
FROM orders_per_customer
GROUP BY CASE WHEN n_orders = 1 THEN 'One-time' ELSE 'Repeat' END;

-- Q8. Running (cumulative) revenue by month - window function
WITH monthly AS (
    SELECT DATE_FORMAT(order_date, '%Y-%m') AS month, SUM(order_value) AS revenue
    FROM v_order_totals
    GROUP BY DATE_FORMAT(order_date, '%Y-%m')
)
SELECT month,
       ROUND(revenue, 2) AS revenue,
       ROUND(SUM(revenue) OVER (ORDER BY month), 2) AS running_total
FROM monthly
ORDER BY month;

-- Q9. Month-over-month growth with LAG
WITH monthly AS (
    SELECT DATE_FORMAT(order_date, '%Y-%m') AS month, SUM(order_value) AS revenue
    FROM v_order_totals
    GROUP BY DATE_FORMAT(order_date, '%Y-%m')
)
SELECT month,
       ROUND(revenue, 2) AS revenue,
       ROUND(LAG(revenue) OVER (ORDER BY month), 2) AS prev_month,
       ROUND(100 * (revenue - LAG(revenue) OVER (ORDER BY month))
             / LAG(revenue) OVER (ORDER BY month), 1) AS growth_pct
FROM monthly
ORDER BY month;

-- Q10. 3-month moving average of revenue
WITH monthly AS (
    SELECT DATE_FORMAT(order_date, '%Y-%m') AS month, SUM(order_value) AS revenue
    FROM v_order_totals
    GROUP BY DATE_FORMAT(order_date, '%Y-%m')
)
SELECT month,
       ROUND(revenue, 2) AS revenue,
       ROUND(AVG(revenue) OVER (ORDER BY month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 2) AS moving_avg_3m
FROM monthly
ORDER BY month;

-- Q11. Rank products inside each category by revenue
SELECT category, product_name, revenue,
       RANK() OVER (PARTITION BY category ORDER BY revenue DESC) AS rank_in_category
FROM (
    SELECT category, product_name, ROUND(SUM(revenue), 2) AS revenue
    FROM v_sales_lines
    GROUP BY product_id, category, product_name
) p
ORDER BY category, rank_in_category;

-- Q12. Top product in each category (CTE + ROW_NUMBER)
WITH ranked AS (
    SELECT category, product_name, SUM(revenue) AS revenue,
           ROW_NUMBER() OVER (PARTITION BY category ORDER BY SUM(revenue) DESC) AS rn
    FROM v_sales_lines
    GROUP BY category, product_id, product_name
)
SELECT category, product_name, ROUND(revenue, 2) AS revenue
FROM ranked
WHERE rn = 1
ORDER BY revenue DESC;

-- Q13. Late deliveries: delivered after the promised date
SELECT o.order_id, c.full_name, o.expected_delivery_date, o.delivered_date,
       DATEDIFF(o.delivered_date, o.expected_delivery_date) AS days_late
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
WHERE o.status = 'Delivered'
  AND o.delivered_date > o.expected_delivery_date
ORDER BY days_late DESC, o.order_id;

-- Q14. On-time delivery rate
SELECT COUNT(*) AS delivered_orders,
       SUM(delivered_date <= expected_delivery_date) AS on_time,
       ROUND(100 * SUM(delivered_date <= expected_delivery_date) / COUNT(*), 1) AS on_time_pct
FROM orders
WHERE status = 'Delivered';

-- Q15. Payment method share
SELECT payment_method,
       COUNT(*)                                  AS payments,
       ROUND(SUM(amount), 2)                     AS amount,
       ROUND(100 * SUM(amount) / SUM(SUM(amount)) OVER (), 1) AS pct_of_amount
FROM payments
GROUP BY payment_method
ORDER BY amount DESC;

-- Q16. Customers who have never placed an order (LEFT JOIN)
SELECT c.customer_id, c.full_name, c.signup_date
FROM customers c
LEFT JOIN orders o ON o.customer_id = c.customer_id
WHERE o.order_id IS NULL;

-- Q17. Products that were never sold
SELECT p.product_id, p.product_name, p.category
FROM products p
WHERE NOT EXISTS (SELECT 1 FROM order_items oi WHERE oi.product_id = p.product_id);

-- Q18. Customers who spent more than the average customer (subquery)
SELECT c.full_name, ROUND(SUM(t.order_value), 2) AS total_spent
FROM customers c
JOIN v_order_totals t ON t.customer_id = c.customer_id
GROUP BY c.customer_id, c.full_name
HAVING SUM(t.order_value) > (
    SELECT AVG(customer_total)
    FROM (SELECT SUM(order_value) AS customer_total
          FROM v_order_totals GROUP BY customer_id) x
)
ORDER BY total_spent DESC;

-- Q19. Cancellation and return rate by month
SELECT DATE_FORMAT(order_date, '%Y-%m') AS month,
       COUNT(*) AS total_orders,
       SUM(status = 'Cancelled') AS cancelled,
       SUM(status = 'Returned')  AS returned,
       ROUND(100 * SUM(status IN ('Cancelled','Returned')) / COUNT(*), 1) AS problem_rate_pct
FROM orders
GROUP BY DATE_FORMAT(order_date, '%Y-%m')
ORDER BY month;

-- Q20. Customer segments by spend (NTILE quartiles)
WITH spend AS (
    SELECT customer_id, SUM(order_value) AS total_spent
    FROM v_order_totals
    GROUP BY customer_id
)
SELECT c.full_name,
       ROUND(s.total_spent, 2) AS total_spent,
       CASE NTILE(4) OVER (ORDER BY s.total_spent DESC)
            WHEN 1 THEN 'Platinum'
            WHEN 2 THEN 'Gold'
            WHEN 3 THEN 'Silver'
            ELSE 'Bronze' END AS segment
FROM spend s
JOIN customers c ON c.customer_id = s.customer_id
ORDER BY s.total_spent DESC;
