-- Calculate monthly orders by channel.
-- Calculate the percentage contribution of each channel.
-- Compare the current month with the previous month.
-- Calculate the growth or decline percentage for each channel.
-- Identify the channel experiencing the fastest growth.

WITH MonthlyChannelOrders AS (
SELECT YEAR(o.order_date) AS Order_Year, MONTH(o.order_date) AS Order_Month,
FORMAT(o.order_date, 'MMM yyyy', 'en-US') AS Month_Year, o.channel AS Channel,
COUNT(oi.order_id) AS Total_Orders
FROM orders o
INNER JOIN order_items oi ON oi.order_id = o.order_id
GROUP BY YEAR(o.order_date), MONTH(o.order_date), FORMAT(o.order_date, 'MMM yyyy', 'en-US'), o.channel
),
ChannelMatrics AS (
SELECT Order_Year, Order_Month, Month_Year, Channel, Total_Orders, 
CAST(Total_Orders * 100.0 / SUM(Total_Orders) OVER (PARTITION BY Order_Year, Order_Month) AS DECIMAL(5,2)) AS Channel_Share_Pct,
LAG(Total_Orders) OVER(PARTITION BY Channel ORDER BY Order_Year, Order_Month) AS Prev_Month_orders
FROM MonthlyChannelOrders
),
GrowthCalculation AS (
SELECT Order_Year, Order_Month, Month_Year, Channel, Total_Orders, Channel_Share_Pct, Prev_Month_orders,
CAST((Total_Orders - Prev_Month_Orders) * 100.0 / NULLIF(Prev_Month_Orders, 0) AS DECIMAL(6,2)) AS MoM_Growth_Pct
FROM ChannelMatrics
)

SELECT Month_Year, Channel, Total_Orders, Channel_Share_Pct, Prev_Month_orders, MoM_Growth_Pct,
CASE WHEN MoM_Growth_Pct IS NOT NULL
AND RANK() OVER(PARTITION BY Order_Year, Order_Month ORDER BY MoM_Growth_Pct DESC) = 1
THEN 'Fastest Growing' ELSE '' END AS Growth_Status
FROM GrowthCalculation
ORDER BY Order_Year, Order_Month, Channel