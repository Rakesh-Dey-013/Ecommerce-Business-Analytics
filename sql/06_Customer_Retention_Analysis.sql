-- Identify customers who placed more than one order.
-- Calculate the first and most recent purchase dates.
-- Calculate the time difference between consecutive orders.
-- Identify customers who purchased in multiple years.
-- Calculate the repeat customer percentage.
-- Rank customers based on purchase frequency.

WITH valid_orders AS (
SELECT o.customer_id, o.order_id, CAST(o.order_date AS DATE) AS order_date,
YEAR(o.order_date) AS order_year,
LAG(CAST(o.order_date AS DATE)) OVER (
PARTITION BY o.customer_id ORDER BY o.order_date, o.order_id) As prev_order_date
FROM orders o
WHERE o.status != 'cancelled'
),
order_gap AS (
SELECT customer_id, order_id, order_date, order_year,
DATEDIFF(DAY, prev_order_date, order_date) AS days_diff_prev_order
FROM valid_orders
),
customer_loyality AS (
SELECT og.customer_id, c.full_name, COUNT(DISTINCT og.order_id) AS total_orders,
MIN(og.order_date) AS first_purchase_date,
MAX(og.order_date) AS recent_purchase_date,
CAST(AVG(CAST(og.days_diff_prev_order AS DECIMAL(10,2))) AS DECIMAL(10,1)) AS avg_days_between_orders,
COUNT(DISTINCT og.order_year) AS active_years,
CASE WHEN COUNT(DISTINCT og.order_year) > 1 THEN 'Yes' ELSE 'No'
END AS multi_year_buyer
FROM order_gap og
INNER JOIN customers c ON og.customer_id = c.customer_id
GROUP BY og.customer_id, c.full_name
HAVING COUNT(DISTINCT og.order_id) > 1
)

SELECT customer_id, full_name AS customer_name, total_orders,
first_purchase_date AS first_purchase, recent_purchase_date AS recent_purchase,
avg_days_between_orders, active_years AS Distinct_Years_Purchased,
multi_year_buyer AS multi_year_customer,
DENSE_RANK() OVER (ORDER BY total_orders DESC) AS frequancy_rank
FROM customer_loyality
ORDER BY frequancy_rank, avg_days_between_orders;




WITH customer_order_count AS (
SELECT customer_id, COUNT(DISTINCT order_id) AS order_count
FROM orders
WHERE status != 'cancelled'
GROUP BY customer_id
)

SELECT COUNT(customer_id) AS total_actice_customers,
SUM(CASE WHEN order_count > 1 THEN 1 ELSE 0 END) AS repeat_customer,
CAST(SUM(CASE WHEN order_count > 1 THEN 1 ELSE 0 END) * 100.0
/ NULLIF(COUNT(customer_id) , 0) AS DECIMAL(10, 2)) AS 'repeat_customer_percentage %'
FROM customer_order_count

