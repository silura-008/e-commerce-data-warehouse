-- Sales Mart
-- Provides sales performance data for departmental reporting.
-- Includes revenue, discounts, costs and profit measures.

CREATE SCHEMA IF NOT EXISTS marts;


-- Detailed sales records with date and dimension references.
-- Exposes financial measures required for sales performance analysis.

CREATE OR REPLACE VIEW marts.sales_performance AS
SELECT
    f.order_id,
    f.order_line_id,
    d.date_value,

    f.website_key,
    w.website_name,

    f.product_key,
    p.product_name,

    f.promotion_key,
    pr.promotion_name,

    f.quantity,
    f.unit_price,
    f.gross_amount,
    f.discount_amount,
    f.net_amount,
    f.cost_amount,
    f.profit_amount

FROM warehouse.fact_sales f

JOIN warehouse.dim_datetime d
    ON f.date_key = d.date_key

LEFT JOIN warehouse.dim_website w
    ON f.website_key = w.website_key

LEFT JOIN warehouse.dim_product p
    ON f.product_key = p.product_key

LEFT JOIN warehouse.dim_promotion pr
    ON f.promotion_key = pr.promotion_key;


-- Aggregated sales performance by product.
-- Helps identify products based on sales volume and profitability.

CREATE OR REPLACE VIEW marts.product_performance AS
SELECT
    f.product_key,
    p.product_name,

    COUNT(DISTINCT f.order_id) AS total_orders,
    SUM(f.quantity) AS total_units_sold,
    SUM(f.gross_amount) AS gross_revenue,
    SUM(f.discount_amount) AS total_discount,
    SUM(f.net_amount) AS net_revenue,
    SUM(f.cost_amount) AS total_cost,
    SUM(f.profit_amount) AS total_profit,

    ROUND(
        SUM(f.profit_amount) * 100.0 /
        NULLIF(SUM(f.net_amount), 0),
        2
    ) AS profit_margin_percentage

FROM warehouse.fact_sales f

LEFT JOIN warehouse.dim_product p
    ON f.product_key = p.product_key

GROUP BY
    f.product_key,
    p.product_name;


-- Aggregated sales performance by website.
-- Allows comparison of sales volume and profitability across websites.

CREATE OR REPLACE VIEW marts.website_performance AS
SELECT
    f.website_key,
    w.website_name,

    COUNT(DISTINCT f.order_id) AS total_orders,
    SUM(f.quantity) AS total_units_sold,
    SUM(f.gross_amount) AS gross_revenue,
    SUM(f.discount_amount) AS total_discount,
    SUM(f.net_amount) AS net_revenue,
    SUM(f.cost_amount) AS total_cost,
    SUM(f.profit_amount) AS total_profit

FROM warehouse.fact_sales f

LEFT JOIN warehouse.dim_website w
    ON f.website_key = w.website_key

GROUP BY
    f.website_key,
    w.website_name;


-- Promotion performance from a sales perspective.
-- Shows the revenue, discounts and profitability associated
-- with each promotion.

CREATE OR REPLACE VIEW marts.promotion_performance AS
SELECT
    f.promotion_key,
    pr.promotion_name,

    COUNT(DISTINCT f.order_id) AS total_orders,
    SUM(f.quantity) AS total_units_sold,
    SUM(f.gross_amount) AS gross_revenue,
    SUM(f.discount_amount) AS total_discount,
    SUM(f.net_amount) AS net_revenue,
    SUM(f.cost_amount) AS total_cost,
    SUM(f.profit_amount) AS total_profit

FROM warehouse.fact_sales f

LEFT JOIN warehouse.dim_promotion pr
    ON f.promotion_key = pr.promotion_key

GROUP BY
    f.promotion_key,
    pr.promotion_name;