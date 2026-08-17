USE ecommerce_analytics;

-- 1. Overall business KPIs
SELECT
    COUNT(DISTINCT o.order_id) AS total_orders,
    COUNT(DISTINCT o.customer_id) AS customers_with_orders,
    ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct/100)),2) AS revenue,
    ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct/100))
          / COUNT(DISTINCT o.order_id), 2) AS average_order_value
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.status = 'Delivered';

-- 2. Monthly revenue and MoM growth
WITH monthly AS (
    SELECT
        DATE_FORMAT(o.order_date, '%Y-%m') AS month,
        SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct/100)) AS revenue
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.status = 'Delivered'
    GROUP BY DATE_FORMAT(o.order_date, '%Y-%m')
)
SELECT
    month,
    ROUND(revenue,2) AS revenue,
    ROUND(LAG(revenue) OVER (ORDER BY month),2) AS previous_month,
    ROUND(
        100 * (revenue - LAG(revenue) OVER (ORDER BY month))
        / NULLIF(LAG(revenue) OVER (ORDER BY month),0), 2
    ) AS mom_growth_pct
FROM monthly
ORDER BY month;

-- 3. Top 10 products by revenue
SELECT
    p.product_id,
    p.product_name,
    p.category,
    ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct/100)),2) AS revenue
FROM products p
JOIN order_items oi ON p.product_id = oi.product_id
JOIN orders o ON oi.order_id = o.order_id
WHERE o.status = 'Delivered'
GROUP BY p.product_id, p.product_name, p.category
ORDER BY revenue DESC
LIMIT 10;

-- 4. Category performance
SELECT
    p.category,
    SUM(oi.quantity) AS units_sold,
    ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct/100)),2) AS revenue,
    ROUND(SUM(oi.quantity * (oi.unit_price - p.cost)),2) AS gross_profit,
    ROUND(
        100 * SUM(oi.quantity * (oi.unit_price - p.cost))
        / NULLIF(SUM(oi.quantity * oi.unit_price),0), 2
    ) AS margin_pct
FROM products p
JOIN order_items oi ON p.product_id = oi.product_id
JOIN orders o ON oi.order_id = o.order_id
WHERE o.status = 'Delivered'
GROUP BY p.category
ORDER BY revenue DESC;

-- 5. Customer lifetime value / RFM base
WITH customer_metrics AS (
    SELECT
        c.customer_id,
        MAX(o.order_date) AS last_order_date,
        COUNT(DISTINCT o.order_id) AS frequency,
        SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct/100)) AS monetary
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.status = 'Delivered'
    GROUP BY c.customer_id
)
SELECT
    customer_id,
    DATEDIFF((SELECT MAX(order_date) FROM orders), last_order_date) AS recency_days,
    frequency,
    ROUND(monetary,2) AS monetary_value,
    NTILE(5) OVER (ORDER BY DATEDIFF((SELECT MAX(order_date) FROM orders), last_order_date) DESC) AS recency_score,
    NTILE(5) OVER (ORDER BY frequency) AS frequency_score,
    NTILE(5) OVER (ORDER BY monetary) AS monetary_score
FROM customer_metrics
ORDER BY monetary_value DESC;

-- 6. Customer segments
WITH metrics AS (
    SELECT
        c.customer_id,
        DATEDIFF((SELECT MAX(order_date) FROM orders), MAX(o.order_date)) AS recency,
        COUNT(DISTINCT o.order_id) AS frequency,
        SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct/100)) AS monetary
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.status = 'Delivered'
    GROUP BY c.customer_id
)
SELECT
    CASE
        WHEN frequency >= 8 AND monetary >= 20000 AND recency <= 60 THEN 'Champions'
        WHEN frequency >= 5 AND monetary >= 10000 THEN 'Loyal'
        WHEN recency <= 60 AND frequency <= 2 THEN 'New / Promising'
        WHEN recency > 180 THEN 'At Risk'
        ELSE 'Regular'
    END AS segment,
    COUNT(*) AS customers,
    ROUND(AVG(monetary),2) AS avg_customer_value
FROM metrics
GROUP BY segment
ORDER BY customers DESC;

-- 7. Repeat purchase rate
WITH customer_orders AS (
    SELECT customer_id, COUNT(DISTINCT order_id) AS order_count
    FROM orders
    WHERE status = 'Delivered'
    GROUP BY customer_id
)
SELECT
    COUNT(*) AS purchasing_customers,
    SUM(order_count >= 2) AS repeat_customers,
    ROUND(100 * SUM(order_count >= 2) / COUNT(*),2) AS repeat_purchase_rate
FROM customer_orders;

-- 8. Revenue by acquisition channel
SELECT
    c.acquisition_channel,
    COUNT(DISTINCT c.customer_id) AS customers,
    COUNT(DISTINCT o.order_id) AS orders,
    ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct/100)),2) AS revenue,
    ROUND(
        SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct/100))
        / NULLIF(COUNT(DISTINCT c.customer_id),0),2
    ) AS revenue_per_customer
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id AND o.status = 'Delivered'
LEFT JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY c.acquisition_channel
ORDER BY revenue DESC;

-- 9. Return rate by category
WITH sold AS (
    SELECT
        p.category,
        SUM(oi.quantity) AS units_sold
    FROM products p
    JOIN order_items oi ON p.product_id = oi.product_id
    JOIN orders o ON oi.order_id = o.order_id
    WHERE o.status = 'Delivered'
    GROUP BY p.category
),
returned AS (
    SELECT
        p.category,
        SUM(r.quantity) AS units_returned
    FROM returns r
    JOIN products p ON r.product_id = p.product_id
    GROUP BY p.category
)
SELECT
    s.category,
    s.units_sold,
    COALESCE(r.units_returned,0) AS units_returned,
    ROUND(100 * COALESCE(r.units_returned,0) / NULLIF(s.units_sold,0),2) AS return_rate_pct
FROM sold s
LEFT JOIN returned r ON s.category = r.category
ORDER BY return_rate_pct DESC;

-- 10. Top customers within each state
WITH customer_revenue AS (
    SELECT
        c.customer_id,
        c.city,
        c.state,
        SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct/100)) AS revenue
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.status = 'Delivered'
    GROUP BY c.customer_id, c.city, c.state
)
SELECT *
FROM (
    SELECT
        customer_id, city, state, ROUND(revenue,2) AS revenue,
        RANK() OVER (PARTITION BY state ORDER BY revenue DESC) AS state_rank
    FROM customer_revenue
) x
WHERE state_rank <= 3
ORDER BY state, state_rank;

-- 11. Product ranking within category
WITH product_revenue AS (
    SELECT
        p.product_id,
        p.product_name,
        p.category,
        SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct/100)) AS revenue
    FROM products p
    JOIN order_items oi ON p.product_id = oi.product_id
    JOIN orders o ON oi.order_id = o.order_id
    WHERE o.status = 'Delivered'
    GROUP BY p.product_id, p.product_name, p.category
)
SELECT
    product_id,
    product_name,
    category,
    ROUND(revenue,2) AS revenue,
    DENSE_RANK() OVER (PARTITION BY category ORDER BY revenue DESC) AS category_rank
FROM product_revenue
ORDER BY category, category_rank;

-- 12. Average rating and revenue by category
SELECT
    p.category,
    ROUND(AVG(r.rating),2) AS avg_rating,
    ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct/100)),2) AS revenue
FROM products p
LEFT JOIN reviews r ON p.product_id = r.product_id
JOIN order_items oi ON p.product_id = oi.product_id
JOIN orders o ON oi.order_id = o.order_id
WHERE o.status = 'Delivered'
GROUP BY p.category
ORDER BY revenue DESC;

-- 13. Customers inactive for 180+ days
SELECT
    c.customer_id,
    c.city,
    c.state,
    MAX(o.order_date) AS last_purchase,
    DATEDIFF((SELECT MAX(order_date) FROM orders), MAX(o.order_date)) AS inactive_days
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
WHERE o.status = 'Delivered'
GROUP BY c.customer_id, c.city, c.state
HAVING inactive_days >= 180
ORDER BY inactive_days DESC;

-- 14. Order basket size
SELECT
    AVG(item_count) AS avg_items_per_order,
    MAX(item_count) AS max_items_in_order
FROM (
    SELECT order_id, SUM(quantity) AS item_count
    FROM order_items
    GROUP BY order_id
) x;

-- 15. Payment method performance
SELECT
    p.payment_method,
    COUNT(*) AS transactions,
    SUM(p.payment_status = 'Success') AS successful_transactions,
    ROUND(100 * SUM(p.payment_status = 'Success') / COUNT(*),2) AS success_rate
FROM payments p
GROUP BY p.payment_method
ORDER BY success_rate DESC;
