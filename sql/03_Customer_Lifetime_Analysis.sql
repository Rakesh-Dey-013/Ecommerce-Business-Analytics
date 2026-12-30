WITH customer_lifetime AS (
SELECT c.customer_id, c.full_name, COUNT(o.order_id) AS total_orders,
CAST(ROUND(SUM(CAST(oi.quantity AS DECIMAL(18, 2)) * oi.unit_price * (1 - oi.discount_pct / 100.0)), 2) AS DECIMAL(18, 2)) AS lifetime_revenue
FROM customers c
INNER JOIN orders o ON o.customer_id = c.customer_id
INNER JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.status = 'delivered'
GROUP BY c.customer_id, c.full_name
),
customer_analysis AS (
SELECT customer_id, full_name, total_orders, lifetime_revenue,
CAST(ROUND(lifetime_revenue / NULLIF(total_orders, 0),2) AS DECIMAL(18,2)) AS avg_order_value,
DENSE_RANK() OVER (ORDER BY lifetime_revenue DESC) spending_rank,
NTILE(3) OVER(ORDER BY lifetime_revenue DESC) AS spending_tier_num,
CASE WHEN total_orders > 1 THEN 'Repeat Buyer' ELSE 'One-Time Buyer' END AS purchase_frequancy
FROM customer_lifetime
)


SELECT spending_rank, customer_id, full_name, total_orders, lifetime_revenue, avg_order_value,
CASE spending_tier_num WHEN 1 THEN 'High Value'
WHEN 2 THEN 'Medium Value' WHEN 3 THEN 'Low Value'
END AS spending_group,
purchase_frequancy
FROM customer_analysis
ORDER BY spending_rank, customer_id;