-- Stage 5: expected values for checking the Power BI measures.
-- Each number on the dashboard should match these results (all dates, no slicer selected).

-- 1. Card KPIs: expected 96,478 orders / 93,358 customers / 13,221,498.11 revenue / 137.04 AOV
SELECT
    COUNT(DISTINCT order_id)                                AS total_orders,
    COUNT(DISTINCT customer_unique_id)                      AS total_customers,
    ROUND(SUM(price), 2)                                    AS total_revenue,
    ROUND(SUM(price) / COUNT(DISTINCT order_id), 2)         AS average_order_value
FROM vw_fact_sales;

-- 2. Every fact row has a product and a customer in the dimensions (both should be 0)
SELECT
    (SELECT COUNT(*) FROM vw_fact_sales f
      WHERE NOT EXISTS (SELECT 1 FROM vw_dim_product p  WHERE p.product_id = f.product_id))                 AS facts_without_product,
    (SELECT COUNT(*) FROM vw_fact_sales f
      WHERE NOT EXISTS (SELECT 1 FROM vw_dim_customer c WHERE c.customer_unique_id = f.customer_unique_id)) AS facts_without_customer;

-- 3. Monthly orders and order growth (%), Jan 2017 - Aug 2018
WITH m AS (
    SELECT DATE_TRUNC('month', order_date)::date AS month,
           COUNT(DISTINCT order_id)              AS orders,
           ROUND(SUM(price), 2)                  AS revenue
    FROM vw_fact_sales
    GROUP BY 1
)
SELECT month, orders, revenue,
       ROUND(100.0 * (orders - LAG(orders) OVER (ORDER BY month)) / LAG(orders) OVER (ORDER BY month), 1) AS order_growth_pct
FROM m
WHERE month BETWEEN '2017-01-01' AND '2018-08-01'
ORDER BY month;

-- 4. Revenue by region
SELECT customer_region,
       COUNT(DISTINCT order_id) AS orders,
       ROUND(SUM(price), 2)     AS revenue,
       ROUND(100.0 * SUM(price) / SUM(SUM(price)) OVER (), 2) AS revenue_pct
FROM vw_fact_sales
GROUP BY 1
ORDER BY revenue DESC;

-- 5. Segments seen through the fact table (should match notebook 04)
SELECT d.segment,
       COUNT(DISTINCT f.customer_unique_id) AS customers,
       ROUND(SUM(f.price), 2)               AS revenue
FROM vw_fact_sales f
JOIN vw_dim_customer d ON d.customer_unique_id = f.customer_unique_id
GROUP BY 1
ORDER BY revenue DESC;
