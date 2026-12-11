-- 1. Customer segment distribution
-- Shows the number of customers and revenue contribution of each segment.

SELECT
    customer_segment,
    COUNT(*) AS total_customers,
    SUM(total_orders) AS total_orders,
    SUM(lifetime_revenue) AS total_revenue,

    ROUND(
        SUM(lifetime_revenue) * 100.0 /
        NULLIF(SUM(SUM(lifetime_revenue)) OVER (), 0),
        2
    ) AS revenue_contribution_percentage

FROM marts.customer_segments
GROUP BY customer_segment
ORDER BY total_revenue DESC;


-- 2. Top 10 customers by lifetime revenue
-- Identifies the customers contributing the most revenue.

SELECT
    customer_id,
    total_orders,
    total_units_purchased,
    lifetime_revenue,
    average_order_value,
    first_purchase_date,
    latest_purchase_date

FROM marts.customer_analytics
ORDER BY lifetime_revenue DESC
LIMIT 10;


-- 3. Repeat customer analysis
-- Measures repeat purchasing activity and its contribution to total customers
-- and revenue.

SELECT
    COUNT(*) AS repeat_customers,

    ROUND(
        COUNT(*) * 100.0 /
        NULLIF((SELECT COUNT(*) FROM marts.customer_analytics), 0),
        2
    ) AS repeat_customer_percentage,

    SUM(total_orders) AS repeat_customer_orders,
    SUM(lifetime_revenue) AS repeat_customer_revenue,

    ROUND(
        AVG(total_orders),
        2
    ) AS average_orders_per_repeat_customer

FROM marts.repeat_customer_analysis;


-- 4. Promotion effectiveness
-- Compares promotions based on customer participation, order volume,
-- revenue and discount amounts.

SELECT
    promotion_name,
    total_customers,
    total_orders,
    total_units_sold,
    gross_revenue,
    total_discount,
    net_revenue,

    ROUND(
        total_discount * 100.0 /
        NULLIF(gross_revenue, 0),
        2
    ) AS discount_percentage,

    ROUND(
        net_revenue /
        NULLIF(total_orders, 0),
        2
    ) AS revenue_per_order

FROM marts.promotion_analysis
ORDER BY net_revenue DESC NULLS LAST;