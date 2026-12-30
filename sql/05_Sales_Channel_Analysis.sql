-- Calculate revenue by sales channel.
-- Calculate each channel's percentage contribution.
-- Calculate average order value by channel.
-- Rank sales channels based on profitability.
-- Compare channel performance year over year.

WITH item_financial AS (
SELECT o.channel, o.order_id, 
CAST(oi.quantity AS DECIMAL(18, 2)) * CAST(oi.unit_price AS DECIMAL(18, 2)) AS gross_revenue,
(CAST(oi.quantity AS DECIMAL(18, 2)) * CAST(oi.unit_price AS DECIMAL(18, 2)) 
	* (1.0 - COALESCE(CAST(oi.discount_pct AS DECIMAL(18, 2)), 0) / 100.0)) 
	- COALESCE(CAST(r.refund_amount AS DECIMAL(18, 2)), 0) AS net_profit
FROM order_items oi
INNER JOIN orders o ON o.order_id = oi.order_id
LEFT JOIN returns r ON r.item_id = oi.item_id
WHERE o.status != 'Cancelled'
),
channel_summary AS (
SELECT channel, CAST(SUM(gross_revenue) AS DECIMAL(18, 2)) AS Revenue,
CAST(SUM(net_profit) AS DECIMAL(18, 2)) AS Profit,
CAST(SUM(gross_revenue) / NULLIF(COUNT(DISTINCT order_id), 0) AS DECIMAL(18, 2)) AS AOV
FROM item_financial
GROUP BY channel
)

SELECT channel, Revenue, Profit, AOV,
CAST((Revenue * 100.0) / NULLIF(SUM(Revenue) OVER (), 0) AS DECIMAL(10, 2)) AS [Contribution %],
    RANK() OVER (ORDER BY Profit DESC) AS Rank
FROM channel_summary
ORDER BY Rank;


WITH yearly_channel_analysis AS (
SELECT o.channel, YEAR(o.order_date) AS order_year,
SUM(CASE WHEN o.status != 'cancelled' 
THEN CAST(oi.quantity AS DECIMAL(18, 2)) * CAST(oi.unit_price AS DECIMAL(18, 2)) ELSE 0
END	) AS yearly_revenue,
SUM(CASE WHEN o.status != 'cancelled' 
THEN (CAST(oi.quantity AS DECIMAL(18, 2)) * CAST(oi.unit_price AS DECIMAL(18, 2)) 
	* (1.0 - COALESCE(CAST(oi.discount_pct AS DECIMAL(18, 2)), 0) / 100.0)) 
	- COALESCE(CAST(r.refund_amount AS DECIMAL(18, 2)), 0) ELSE 0 END)
	AS yearly_profit
FROM order_items oi
INNER JOIN orders o ON o.order_id = oi.order_id
LEFT JOIN returns r ON r.item_id = oi.item_id
GROUP BY o.channel, YEAR(o.order_date)
)

SELECT channel, order_year AS Year,
CAST(yearly_revenue AS DECIMAL(18, 2)) AS Revenue,
CAST(LAG(yearly_revenue) OVER (PARTITION BY channel ORDER BY order_year) AS DECIMAL(18, 2)) AS Prev_Year_Revenue,
CAST(((yearly_revenue - LAG(yearly_revenue) OVER (PARTITION BY channel ORDER BY order_year)) * 100.0) 
	/ NULLIF(LAG(yearly_revenue) OVER (PARTITION BY channel ORDER BY order_year), 0) 
    AS DECIMAL(10, 2)) AS [YoY Revenue Growth %],
CAST(yearly_profit AS DECIMAL(18, 2)) AS Profit
FROM yearly_channel_analysis
ORDER BY channel, order_year;