
-- 1. Top 10 products by revenue
-- Identifies the highest-revenue products and compares their profitability.

SELECT
    product_name,
    total_orders,
    total_units_sold,
    net_revenue,
    total_cost,
    total_profit,
    profit_margin_percentage
FROM marts.product_performance
ORDER BY net_revenue DESC NULLS LAST
LIMIT 10;


-- 2. Website performance comparison
-- Compares sales volume, revenue and profitability across websites.

SELECT
    website_name,
    total_orders,
    total_units_sold,
    gross_revenue,
    total_discount,
    net_revenue,
    total_cost,
    total_profit,

    ROUND(
        total_profit * 100.0 /
        NULLIF(net_revenue, 0),
        2
    ) AS profit_margin_percentage

FROM marts.website_performance
ORDER BY net_revenue DESC NULLS LAST;


-- 3. Promotion performance
-- Compares promotions based on revenue, discounts and profitability.

SELECT
    promotion_name,
    total_orders,
    total_units_sold,
    gross_revenue,
    total_discount,
    net_revenue,
    total_profit,

    ROUND(
        total_discount * 100.0 /
        NULLIF(gross_revenue, 0),
        2
    ) AS discount_percentage,

    ROUND(
        total_profit * 100.0 /
        NULLIF(net_revenue, 0),
        2
    ) AS profit_margin_percentage

FROM marts.promotion_performance
ORDER BY net_revenue DESC NULLS LAST;