WITH product_analysis AS (
SELECT p.category, p.product_id, p.product_name, SUM(oi.quantity) AS total_quantity_sold,
-- Gross Revenue (before discount)
CAST(ROUND(SUM(CAST(oi.quantity AS DECIMAL(18, 2)) * oi.unit_price), 2) AS DECIMAL(18, 2)) AS total_revenue,
-- Net Revenue / Profit (after discount)
CAST(ROUND(SUM(CAST(oi.quantity AS DECIMAL(18, 2)) * oi.unit_price * (1 - oi.discount_pct / 100.0)), 2) AS DECIMAL(18, 2)) AS total_profit
FROM products p
INNER JOIN order_items oi ON oi.product_id = p.product_id
INNER JOIN orders o ON o.order_id = oi.order_id
WHERE o.status = 'delivered'
GROUP BY p.category, p.product_id, p.product_name
),
product_ranking AS (
SELECT category, product_id, product_name, total_quantity_sold, total_revenue, total_profit,
DENSE_RANK() OVER (PARTITION BY category ORDER BY total_revenue DESC) AS category_ranking
FROM product_analysis
)

SELECT category_ranking, category, product_id, product_name, total_quantity_sold, total_revenue, total_profit
FROM product_ranking
WHERE category_ranking <= 3
ORDER BY category_ranking, category;