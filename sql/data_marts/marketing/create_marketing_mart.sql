-- Marketing Mart
-- Provides customer purchasing behaviour and promotion data
-- for marketing analysis.
-- Customer contact information is intentionally excluded.

CREATE SCHEMA IF NOT EXISTS marts;


-- Customer-level purchasing statistics.
-- Groups by the business customer_id to combine historical
-- SCD Type 2 versions of the same customer.

CREATE OR REPLACE VIEW marts.customer_analytics AS
SELECT
    c.customer_id,
    COUNT(DISTINCT f.order_id) AS total_orders,
    SUM(f.quantity) AS total_units_purchased,
    SUM(f.net_amount) AS lifetime_revenue,
    MIN(d.date_value) AS first_purchase_date,
    MAX(d.date_value) AS latest_purchase_date,
    ROUND(
        SUM(f.net_amount) /
        NULLIF(COUNT(DISTINCT f.order_id), 0),
        2
    ) AS average_order_value
FROM warehouse.fact_sales f
JOIN warehouse.dim_customer c
    ON f.customer_key = c.customer_key
JOIN warehouse.dim_datetime d
    ON f.date_key = d.date_key
GROUP BY c.customer_id;


-- Customer segmentation based on lifetime revenue.
-- Revenue thresholds are business rules and can be adjusted
-- according to the organisation's segmentation criteria.

CREATE OR REPLACE VIEW marts.customer_segments AS
SELECT
    customer_id,
    total_orders,
    total_units_purchased,
    lifetime_revenue,
    first_purchase_date,
    latest_purchase_date,
    average_order_value,
    CASE
        WHEN lifetime_revenue >= 1000 THEN 'High Value'
        WHEN lifetime_revenue >= 500 THEN 'Medium Value'
        ELSE 'Low Value'
    END AS customer_segment
FROM marts.customer_analytics;


-- Identifies customers who have placed multiple orders.
-- Useful for analysing repeat purchasing behaviour.

CREATE OR REPLACE VIEW marts.repeat_customer_analysis AS
SELECT
    customer_id,
    total_orders,
    total_units_purchased,
    lifetime_revenue,
    first_purchase_date,
    latest_purchase_date,
    average_order_value
FROM marts.customer_analytics
WHERE total_orders > 1;


-- Promotion analysis from a marketing perspective.
-- Measures promotion usage, customer participation and revenue.

CREATE OR REPLACE VIEW marts.promotion_analysis AS
SELECT
    f.promotion_key,
    p.promotion_name,

    COUNT(DISTINCT f.order_id) AS total_orders,

    COUNT(DISTINCT c.customer_id) FILTER (
        WHERE c.customer_key <> -1
    ) AS total_customers,

    SUM(f.quantity) AS total_units_sold,
    SUM(f.gross_amount) AS gross_revenue,
    SUM(f.discount_amount) AS total_discount,
    SUM(f.net_amount) AS net_revenue

FROM warehouse.fact_sales f

LEFT JOIN warehouse.dim_promotion p
    ON f.promotion_key = p.promotion_key

LEFT JOIN warehouse.dim_customer c
    ON f.customer_key = c.customer_key

GROUP BY
    f.promotion_key,
    p.promotion_name;