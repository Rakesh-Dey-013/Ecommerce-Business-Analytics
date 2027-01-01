-- Calculate total discount amount.
-- Calculate average discount percentage by category.
-- Calculate gross profit and profit margin.
-- Compare discounted and non-discounted sales.
-- Identify products where discounts significantly reduce profit.
-- Rank categories based on profit margin.

WITH item_matrics AS (
SELECT p.category,
-- Gross Revenue before discounts
CAST(oi.quantity AS DECIMAL(18, 2)) * CAST(oi.unit_price AS DECIMAL(18, 2)) AS gross_revenue,
-- Discount Amount in currency
(CAST(oi.quantity AS DECIMAL(18, 2)) * CAST(oi.unit_price AS DECIMAL(18, 2))) 
    * (COALESCE(CAST(oi.discount_pct AS DECIMAL(18, 4)), 0) / 100.0) AS discount_amount,
-- Net Profit (Net Revenue after discounts and refunds)
(CAST(oi.quantity AS DECIMAL(18, 2)) * CAST(oi.unit_price AS DECIMAL(18, 2)) 
    * (1.0 - COALESCE(CAST(oi.discount_pct AS DECIMAL(18, 4)), 0) / 100.0)) 
    - COALESCE(CAST(r.refund_amount AS DECIMAL(18, 2)), 0) AS net_profit,
COALESCE(CAST(oi.discount_pct AS DECIMAL(18, 2)), 0) AS discount_pct
FROM products p
INNER JOIN order_items oi ON oi.product_id = p.product_id
INNER JOIN orders o ON o.order_id = oi.order_id
LEFT JOIN returns r ON r.item_id = oi.item_id
WHERE o.status != 'Cancelled'
),
category_summary AS (
SELECT category, CAST(SUM(gross_revenue) AS DECIMAL(18,2)) AS revenue,
CAST(SUM(discount_amount) AS DECIMAL(18,2)) AS discount,
CAST(AVG(discount_pct) AS DECIMAL(18,2)) AS [avg discount %],
CAST(SUM(net_profit) AS DECIMAL(18,2)) AS profit,
CAST((SUM(net_profit) * 100.0) / NULLIF(SUM(gross_revenue), 0) AS DECIMAL(10, 2)) AS [Profit Margin %]
FROM item_matrics
GROUP BY category
)

SELECT category, revenue, discount, [avg discount %], profit, [Profit Margin %],
RANK() OVER (ORDER BY [Profit Margin %] DESC) AS Rank
FROM category_summary
ORDER BY Rank


WITH product_discount_impact AS (
SELECT p.product_id, p.product_name, p.category,
SUM(CAST(oi.quantity AS DECIMAL(18, 2)) * CAST(oi.unit_price AS DECIMAL(18, 2))) AS gross_revenue,
SUM((CAST(oi.quantity AS DECIMAL(18, 2)) * CAST(oi.unit_price AS DECIMAL(18, 2))) 
    * (COALESCE(CAST(oi.discount_pct AS DECIMAL(18, 4)), 0) / 100.0)) AS total_discount,
SUM((CAST(oi.quantity AS DECIMAL(18, 2)) * CAST(oi.unit_price AS DECIMAL(18, 2)) 
    * (1.0 - COALESCE(CAST(oi.discount_pct AS DECIMAL(18, 4)), 0) / 100.0)) 
    - COALESCE(CAST(r.refund_amount AS DECIMAL(18, 2)), 0)) AS net_profit,
AVG(COALESCE(CAST(oi.discount_pct AS DECIMAL(18, 2)), 0)) AS avg_discount_pct
FROM products p
INNER JOIN order_items oi ON oi.product_id = p.product_id
INNER JOIN orders o ON o.order_id = oi.order_id
LEFT JOIN returns r ON r.item_id = oi.item_id
WHERE o.status != 'Cancelled'
GROUP BY p.product_id, p.product_name, p.category
)

SELECT product_name AS Product, category AS Category,
CAST(gross_revenue AS DECIMAL(18, 2)) AS Gross_Revenue,
CAST(total_discount AS DECIMAL(18, 2)) AS Total_Discount,
CAST(avg_discount_pct AS DECIMAL(5, 2)) AS [Avg Discount %],
CAST(net_profit AS DECIMAL(18, 2)) AS Net_Profit,
CAST((net_profit * 100.0) / NULLIF(gross_revenue, 0) AS DECIMAL(10, 2)) AS [Profit Margin %]
FROM product_discount_impact
WHERE total_discount > 0 
  AND ((net_profit * 100.0) / NULLIF(gross_revenue, 0)) < 75.0
ORDER BY Total_Discount DESC, [Profit Margin %] ASC;
