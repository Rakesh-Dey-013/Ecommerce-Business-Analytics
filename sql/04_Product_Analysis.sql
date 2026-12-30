WITH sold_items AS (
SELECT p.product_id, p.product_name, p.category,
SUM(CAST(oi.quantity AS INT)) AS total_quantity_sold
FROM products p
INNER JOIN order_items oi ON oi.product_id = p.product_id
INNER JOIN orders o ON o.order_id = oi.order_id
WHERE o.status = 'delivered'
GROUP BY p.product_id, p.product_name, p.category
),
returned_items AS (
SELECT oi.product_id,
SUM(CAST(oi.quantity AS INT)) AS total_returned_qty
FROM returns r
INNER JOIN order_items oi ON oi.item_id = r.item_id
GROUP BY oi.product_id
)

SELECT TOP 10
s.product_id, s.product_name, s.category, s.total_quantity_sold,
CAST(ROUND((CAST(COALESCE(r.total_returned_qty, 0) AS DECIMAL(18, 2)) / NULLIF(s.total_quantity_sold, 0)) * 100, 
2) AS DECIMAL(10, 2)) AS return_rate_pct
FROM sold_items s
LEFT JOIN returned_items r ON r.product_id = s.product_id
ORDER BY return_rate_pct DESC, total_returned_qty DESC;


SELECT 
COALESCE(r.reason, 'Not Specified') AS return_reason,
COUNT(r.return_id) AS return_occurrences,
SUM(CAST(oi.quantity AS INT)) AS total_units_returned,
CAST(ROUND((COUNT(r.return_id) * 100.0) / NULLIF(SUM(COUNT(r.return_id)) OVER (), 0), 2) AS DECIMAL(10, 2)) AS pct_of_total_returns
FROM returns r
INNER JOIN order_items oi ON oi.item_id = r.item_id
GROUP BY COALESCE(r.reason, 'Not Specified')
ORDER BY total_units_returned DESC, return_occurrences DESC;


WITH category_sales AS (
SELECT p.category, SUM(CAST(oi.quantity AS INT)) AS total_sold
FROM products p
INNER JOIN order_items oi ON oi.product_id = p.product_id
INNER JOIN orders o ON o.order_id = oi.order_id
WHERE o.status = 'delivered'
GROUP BY p.category
),
category_returns AS (
SELECT p.category, SUM(CAST(oi.quantity AS INT)) AS total_return
FROM products p
INNER JOIN order_items oi ON p.product_id = oi.product_id
INNER JOIN returns r ON r.item_id = oi.item_id
GROUP BY p.category
)

SELECT cs.category, cs.total_sold,
COALESCE(cr.total_return, 0) AS total_return,
CAST(ROUND((CAST(COALESCE(cr.total_return, 0) AS DECIMAL(18, 2)) / NULLIF(cs.total_sold, 0)) * 100, 2) AS DECIMAL(10, 2)) AS category_return_rate_pct
FROM category_sales cs
LEFT JOIN category_returns cr ON cr.category = cs.category
ORDER BY category_return_rate_pct DESC;