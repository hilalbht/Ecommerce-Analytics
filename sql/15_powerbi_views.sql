-- Stage 5: views for the Power BI model (star schema).
-- Run AFTER notebooks/04_customer_segmentation.ipynb, which creates the customer_rfm table.
-- Same metric rules as the SQL and Python work: delivered orders only, revenue = order_items.price,
-- customers = customer_unique_id.

-- Fact table: one row per item of a delivered order.
-- Customer state is taken per order (39 customer_unique_id values appear with more than one state).
CREATE OR REPLACE VIEW vw_fact_sales AS
SELECT
    oi.order_id,
    oi.order_item_id,
    oi.product_id,
    c.customer_unique_id,
    c.customer_state,
    CASE
        WHEN c.customer_state IN ('AC','AP','AM','PA','RO','RR','TO')           THEN 'North'
        WHEN c.customer_state IN ('AL','BA','CE','MA','PB','PE','PI','RN','SE') THEN 'Northeast'
        WHEN c.customer_state IN ('DF','GO','MT','MS')                          THEN 'Center-West'
        WHEN c.customer_state IN ('ES','MG','RJ','SP')                          THEN 'Southeast'
        WHEN c.customer_state IN ('PR','RS','SC')                               THEN 'South'
    END                                   AS customer_region,
    o.order_purchase_timestamp::date      AS order_date,
    oi.price,
    oi.freight_value
FROM order_items oi
JOIN orders    o ON o.order_id    = oi.order_id
JOIN customers c ON c.customer_id = o.customer_id
WHERE o.order_status = 'delivered';

-- Product dimension: English category name; products without a category are 'unknown'.
CREATE OR REPLACE VIEW vw_dim_product AS
SELECT
    p.product_id,
    COALESCE(t.product_category_name_english, 'unknown') AS category
FROM products p
LEFT JOIN product_category_translation t
       ON t.product_category_name = p.product_category_name;

-- Customer dimension: RFM scores and segment computed in Python (notebook 04).
CREATE OR REPLACE VIEW vw_dim_customer AS
SELECT customer_unique_id, recency, frequency, monetary, "R", "F", "M", segment
FROM customer_rfm;
