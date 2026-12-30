-- 1. Store the base monthly revenue in a temp table
SELECT 
    FORMAT(o.order_date, 'MMM yyyy') AS sales_month,
    MIN(o.order_date) AS sort_date,
    CAST(ROUND(SUM(CAST(oi.quantity AS DECIMAL(18, 2)) * oi.unit_price * (1 - oi.discount_pct / 100.0)), 2) AS DECIMAL(18, 2)) AS monthly_revenue
INTO #monthly_revenue
FROM order_items oi
INNER JOIN orders o ON o.order_id = oi.order_id
WHERE o.status = 'delivered'
GROUP BY FORMAT(o.order_date, 'MMM yyyy');

-- 2. First Query: Monthly trend & moving average
WITH lagged_revenue AS (
    SELECT 
        sales_month,
        sort_date,
        monthly_revenue,
        LAG(monthly_revenue) OVER (ORDER BY sort_date) AS prev_monthly_revenue
    FROM #monthly_revenue
)
SELECT 
    sales_month,
    monthly_revenue,
    prev_monthly_revenue,
    CAST(ROUND(((monthly_revenue - prev_monthly_revenue) / NULLIF(prev_monthly_revenue, 0)) * 100, 2) AS DECIMAL(10, 2)) AS mom_growth_pct,
    CAST(ROUND(AVG(monthly_revenue) OVER (ORDER BY sort_date ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 2) AS DECIMAL(18, 2)) AS three_month_moving_avg
FROM lagged_revenue
ORDER BY sort_date;

-- 3. Second Query: Highest & lowest months
WITH ranked_months AS (
    SELECT 
        sales_month,
        monthly_revenue,
        RANK() OVER (ORDER BY monthly_revenue DESC) AS high_rank,
        RANK() OVER (ORDER BY monthly_revenue ASC) AS low_rank
    FROM #monthly_revenue
)
SELECT 
    CASE 
        WHEN high_rank = 1 THEN 'Highest Revenue Month'
        WHEN low_rank = 1 THEN 'Lowest Revenue Month'
    END AS revenue_category,
    sales_month,
    monthly_revenue
FROM ranked_months
WHERE high_rank = 1 OR low_rank = 1
ORDER BY monthly_revenue DESC;

-- Clean up
DROP TABLE #monthly_revenue;
