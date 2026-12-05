-- Stage 6: delivery cost and lateness by region (supports the recommendations report).
-- Delivered orders only. Late = delivered date after the estimated date (day level), as in sql/13;
-- the 8 delivered orders without a delivery date are left out of the late share.
WITH siparis AS (
    SELECT o.order_id,
           f.customer_region,
           SUM(f.price)         AS urun,
           SUM(f.freight_value) AS kargo
    FROM vw_fact_sales f
    JOIN orders o ON o.order_id = f.order_id
    GROUP BY 1, 2
),
gecikme AS (
    SELECT order_id,
           order_delivered_customer_date::date - order_estimated_delivery_date::date AS gun_farki
    FROM orders
    WHERE order_status = 'delivered'
      AND order_delivered_customer_date IS NOT NULL
)
SELECT s.customer_region,
       COUNT(*)                                             AS siparis,
       ROUND(AVG(s.urun), 2)                                AS siparis_basina_urun,
       ROUND(AVG(s.kargo), 2)                               AS siparis_basina_kargo,
       ROUND(100.0 * SUM(s.kargo) / SUM(s.urun), 2)         AS kargo_urun_orani_yuzde,
       ROUND(100.0 * AVG(CASE WHEN g.gun_farki IS NULL THEN NULL WHEN g.gun_farki > 0 THEN 1.0 ELSE 0 END), 2) AS gec_teslim_yuzde
FROM siparis s
LEFT JOIN gecikme g ON g.order_id = s.order_id
GROUP BY 1
ORDER BY siparis DESC;
