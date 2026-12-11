/*
    A collection of analytical queries for exploring sales,
    customers, products, promotions, websites, and profitability.

    Warehouse grain:
    One row in warehouse.fact_sales represents one order line.

    Notes:
    - Queries use the current warehouse schema.
    - The date dimension uses date_key (YYYYMMDD) and date_value.
    - Customer dimension is SCD Type 2. Queries that aggregate
      customers use customer_id to combine historical versions.
    - Special dimension records use surrogate key -1.
*/


/* 
   01. OVERALL SALES PERFORMANCE
   

   Purpose:
   Retrieve high-level sales KPIs for the entire warehouse.

   Analysis:
   - Total revenue after discounts
   - Gross sales before discounts
   - Total discounts
   - Total product cost
   - Total profit
   - Number of orders and order lines
   - Units sold
   - Average order value
*/

SELECT
    COUNT(DISTINCT order_id) AS total_orders,
    COUNT(*) AS total_order_lines,
    SUM(quantity) AS units_sold,
    SUM(gross_amount) AS gross_sales,
    SUM(discount_amount) AS total_discounts,
    SUM(net_amount) AS net_revenue,
    SUM(cost_amount) AS total_cost,
    SUM(profit_amount) AS total_profit,
    ROUND(
        SUM(net_amount) / NULLIF(COUNT(DISTINCT order_id), 0),
        2
    ) AS average_order_value
FROM warehouse.fact_sales;


/* 
   02. MONTHLY SALES TREND
   

   Purpose:
   Analyze how sales revenue changes from month to month.

   Analysis:
   - Monthly revenue
   - Number of orders
   - Units sold
   - Month-over-month revenue change

   Technique:
   LAG() compares each month's revenue with the previous month.
*/

WITH monthly_sales AS (
    SELECT
        DATE_TRUNC('month', d.date_value)::DATE AS sales_month,
        SUM(f.net_amount) AS monthly_revenue,
        COUNT(DISTINCT f.order_id) AS total_orders,
        SUM(f.quantity) AS units_sold
    FROM warehouse.fact_sales AS f
    JOIN warehouse.dim_datetime AS d
        ON f.date_key = d.date_key
    GROUP BY DATE_TRUNC('month', d.date_value)::DATE
),
monthly_comparison AS (
    SELECT
        sales_month,
        monthly_revenue,
        total_orders,
        units_sold,
        LAG(monthly_revenue) OVER (
            ORDER BY sales_month
        ) AS previous_month_revenue
    FROM monthly_sales
)
SELECT
    sales_month,
    monthly_revenue,
    total_orders,
    units_sold,
    previous_month_revenue,
    monthly_revenue - previous_month_revenue AS revenue_change,
    ROUND(
        100.0 * (monthly_revenue - previous_month_revenue)
        / NULLIF(previous_month_revenue, 0),
        2
    ) AS revenue_change_percentage
FROM monthly_comparison
ORDER BY sales_month;


/* 
   03. SALES PERFORMANCE BY PRODUCT CATEGORY
   

   Purpose:
   Identify which product categories generate the most revenue
   and profit.

   Analysis:
   - Revenue by category
   - Units sold
   - Number of order lines
   - Total profit
   - Average selling amount per unit
*/

SELECT
    p.category,
    SUM(f.quantity) AS units_sold,
    COUNT(*) AS total_order_lines,
    SUM(f.net_amount) AS total_revenue,
    SUM(f.profit_amount) AS total_profit,
    ROUND(
        SUM(f.net_amount) / NULLIF(SUM(f.quantity), 0),
        2
    ) AS average_revenue_per_unit
FROM warehouse.fact_sales AS f
JOIN warehouse.dim_product AS p
    ON f.product_key = p.product_key
WHERE f.product_key <> -1
GROUP BY p.category
ORDER BY total_revenue DESC;


/* 
   04. TOP 10 PRODUCTS BY REVENUE
   

   Purpose:
   Find the ten products that generate the highest revenue.

   Analysis:
   - Product name and category
   - Units sold
   - Revenue
   - Profit

   The result is useful for identifying high-performing products.
*/

SELECT
    p.product_id,
    p.product_name,
    p.category,
    p.brand,
    SUM(f.quantity) AS units_sold,
    SUM(f.net_amount) AS total_revenue,
    SUM(f.profit_amount) AS total_profit
FROM warehouse.fact_sales AS f
JOIN warehouse.dim_product AS p
    ON f.product_key = p.product_key
WHERE f.product_key <> -1
GROUP BY
    p.product_id,
    p.product_name,
    p.category,
    p.brand
ORDER BY total_revenue DESC
LIMIT 10;


/* 
   05. WEBSITE PERFORMANCE COMPARISON
   

   Purpose:
   Compare sales performance across the different e-commerce
   websites.

   Analysis:
   - Number of orders
   - Units sold
   - Revenue
   - Discounts
   - Profit
*/

SELECT
    w.website_name,
    w.region,
    w.currency,
    COUNT(DISTINCT f.order_id) AS total_orders,
    SUM(f.quantity) AS units_sold,
    SUM(f.net_amount) AS total_revenue,
    SUM(f.discount_amount) AS total_discounts,
    SUM(f.profit_amount) AS total_profit
FROM warehouse.fact_sales AS f
JOIN warehouse.dim_website AS w
    ON f.website_key = w.website_key
WHERE f.website_key <> -1
GROUP BY
    w.website_name,
    w.region,
    w.currency
ORDER BY total_revenue DESC;


/* 
   06. PROMOTION PERFORMANCE
   

   Purpose:
   Evaluate sales generated through promotions.

   Analysis:
   - Orders associated with each promotion
   - Units sold
   - Revenue after discounts
   - Total discount amount

   The special promotion member (-1) is shown separately.
*/

SELECT
    CASE
        WHEN p.promotion_key = -1
            THEN 'No Promotion / Unknown'
        ELSE p.promotion_name
    END AS promotion,
    p.discount_type,
    p.discount_value,
    COUNT(DISTINCT f.order_id) AS total_orders,
    SUM(f.quantity) AS units_sold,
    SUM(f.gross_amount) AS gross_sales,
    SUM(f.discount_amount) AS total_discounts,
    SUM(f.net_amount) AS net_revenue
FROM warehouse.fact_sales AS f
JOIN warehouse.dim_promotion AS p
    ON f.promotion_key = p.promotion_key
GROUP BY
    p.promotion_key,
    p.promotion_name,
    p.discount_type,
    p.discount_value
ORDER BY net_revenue DESC;


/* 
   07. CUSTOMER LIFETIME SALES SUMMARY
   

   Purpose:
   Calculate the sales contribution of each customer.

   Important:
   dim_customer uses SCD Type 2, so one customer can have
   multiple dimension rows. Grouping by customer_id combines
   sales associated with all historical versions of that customer.

   Analysis:
   - Number of orders
   - Units purchased
   - Lifetime revenue
   - Lifetime profit
*/

SELECT
    c.customer_id,
    MAX(c.first_name) AS first_name,
    MAX(c.last_name) AS last_name,
    COUNT(DISTINCT f.order_id) AS total_orders,
    SUM(f.quantity) AS units_purchased,
    SUM(f.net_amount) AS lifetime_revenue,
    SUM(f.profit_amount) AS lifetime_profit
FROM warehouse.fact_sales AS f
JOIN warehouse.dim_customer AS c
    ON f.customer_key = c.customer_key
WHERE f.customer_key <> -1
GROUP BY c.customer_id
ORDER BY lifetime_revenue DESC;


/* 
   08. REPEAT CUSTOMER ANALYSIS
   

   Purpose:
   Identify customers who have placed more than one order.

   Analysis:
   - Number of orders per customer
   - Total revenue per customer

   HAVING filters the aggregated customer results.
*/

SELECT
    c.customer_id,
    MAX(c.first_name) AS first_name,
    MAX(c.last_name) AS last_name,
    COUNT(DISTINCT f.order_id) AS total_orders,
    SUM(f.net_amount) AS total_revenue
FROM warehouse.fact_sales AS f
JOIN warehouse.dim_customer AS c
    ON f.customer_key = c.customer_key
WHERE f.customer_key <> -1
GROUP BY c.customer_id
HAVING COUNT(DISTINCT f.order_id) > 1
ORDER BY total_orders DESC, total_revenue DESC;


/* 
   09. RANK PRODUCTS WITHIN EACH CATEGORY
   

   Purpose:
   Rank products based on revenue within their own category.

   Technique:
   RANK() is a window function. It ranks products without
   collapsing the individual product rows.

   Products with equal revenue receive the same rank.
*/

WITH product_revenue AS (
    SELECT
        p.category,
        p.product_id,
        p.product_name,
        SUM(f.net_amount) AS total_revenue
    FROM warehouse.fact_sales AS f
    JOIN warehouse.dim_product AS p
        ON f.product_key = p.product_key
    WHERE f.product_key <> -1
    GROUP BY
        p.category,
        p.product_id,
        p.product_name
),
ranked_products AS (
    SELECT
        category,
        product_id,
        product_name,
        total_revenue,
        RANK() OVER (
            PARTITION BY category
            ORDER BY total_revenue DESC
        ) AS category_rank
    FROM product_revenue
)
SELECT
    category,
    product_id,
    product_name,
    total_revenue,
    category_rank
FROM ranked_products
WHERE category_rank <= 3
ORDER BY category, category_rank;


/* 
   10. RUNNING REVENUE TOTAL
   

   Purpose:
   Calculate cumulative revenue over the sales period.

   Technique:
   SUM() OVER() calculates a running total while retaining
   one result row per day.
*/

WITH daily_sales AS (
    SELECT
        d.date_value AS sales_date,
        SUM(f.net_amount) AS daily_revenue
    FROM warehouse.fact_sales AS f
    JOIN warehouse.dim_datetime AS d
        ON f.date_key = d.date_key
    GROUP BY d.date_value
)
SELECT
    sales_date,
    daily_revenue,
    SUM(daily_revenue) OVER (
        ORDER BY sales_date
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS cumulative_revenue
FROM daily_sales
ORDER BY sales_date;


/* 
   11. AVERAGE ORDER VALUE BY MONTH
   

   Purpose:
   Calculate the average order value for each month.

   Method:
   First calculate the total value of each order. Then calculate
   the average of those order totals for each month.

   This avoids incorrectly averaging individual order-line values.
*/

WITH order_totals AS (
    SELECT
        f.order_id,
        DATE_TRUNC('month', d.date_value)::DATE AS sales_month,
        SUM(f.net_amount) AS order_total
    FROM warehouse.fact_sales AS f
    JOIN warehouse.dim_datetime AS d
        ON f.date_key = d.date_key
    GROUP BY
        f.order_id,
        DATE_TRUNC('month', d.date_value)::DATE
)
SELECT
    sales_month,
    COUNT(*) AS total_orders,
    ROUND(AVG(order_total), 2) AS average_order_value,
    SUM(order_total) AS monthly_revenue
FROM order_totals
GROUP BY sales_month
ORDER BY sales_month;


/* 
   12. PROFIT MARGIN BY PRODUCT CATEGORY
   

   Purpose:
   Compare profitability across product categories.

   Profit margin:
   Total profit / Net revenue * 100

   NULLIF prevents division by zero.
*/

SELECT
    p.category,
    SUM(f.net_amount) AS total_revenue,
    SUM(f.cost_amount) AS total_cost,
    SUM(f.profit_amount) AS total_profit,
    ROUND(
        100.0 * SUM(f.profit_amount)
        / NULLIF(SUM(f.net_amount), 0),
        2
    ) AS profit_margin_percentage
FROM warehouse.fact_sales AS f
JOIN warehouse.dim_product AS p
    ON f.product_key = p.product_key
WHERE f.product_key <> -1
GROUP BY p.category
ORDER BY profit_margin_percentage DESC;


/* 
   13. CUSTOMER SEGMENTATION BY LIFETIME REVENUE
   

   Purpose:
   Group customers into simple revenue-based segments.

   Technique:
   CASE assigns a segment based on each customer's total
   historical revenue.

   The thresholds are illustrative business rules and can be
   adjusted for the dataset.
*/

WITH customer_revenue AS (
    SELECT
        c.customer_id,
        SUM(f.net_amount) AS lifetime_revenue
    FROM warehouse.fact_sales AS f
    JOIN warehouse.dim_customer AS c
        ON f.customer_key = c.customer_key
    WHERE f.customer_key <> -1
    GROUP BY c.customer_id
),
customer_segments AS (
    SELECT
        customer_id,
        lifetime_revenue,
        CASE
            WHEN lifetime_revenue >= 2000 THEN 'High Value'
            WHEN lifetime_revenue >= 750 THEN 'Medium Value'
            ELSE 'Low Value'
        END AS customer_segment
    FROM customer_revenue
)
SELECT
    customer_segment,
    COUNT(*) AS customer_count,
    ROUND(AVG(lifetime_revenue), 2) AS average_customer_revenue,
    SUM(lifetime_revenue) AS segment_revenue
FROM customer_segments
GROUP BY customer_segment
ORDER BY segment_revenue DESC;


/* 
   14. SALES BY DAY OF THE WEEK
   

   Purpose:
   Identify which weekdays generate the most sales.

   Analysis:
   - Number of orders
   - Units sold
   - Revenue by weekday
*/

SELECT
    d.weekday,
    EXTRACT(ISODOW FROM d.date_value) AS weekday_number,
    COUNT(DISTINCT f.order_id) AS total_orders,
    SUM(f.quantity) AS units_sold,
    SUM(f.net_amount) AS total_revenue
FROM warehouse.fact_sales AS f
JOIN warehouse.dim_datetime AS d
    ON f.date_key = d.date_key
GROUP BY
    d.weekday,
    EXTRACT(ISODOW FROM d.date_value)
ORDER BY weekday_number;


/* 
   15. REVENUE CONTRIBUTION BY PRODUCT
   

   Purpose:
   Calculate how much each product contributes to total
   warehouse revenue.

   Technique:
   SUM() OVER() calculates total revenue across all products.
   The percentage expresses each product's share of that total.
*/

WITH product_sales AS (
    SELECT
        p.product_id,
        p.product_name,
        SUM(f.net_amount) AS product_revenue
    FROM warehouse.fact_sales AS f
    JOIN warehouse.dim_product AS p
        ON f.product_key = p.product_key
    WHERE f.product_key <> -1
    GROUP BY
        p.product_id,
        p.product_name
)
SELECT
    product_id,
    product_name,
    product_revenue,
    ROUND(
        100.0 * product_revenue
        / NULLIF(SUM(product_revenue) OVER (), 0),
        2
    ) AS revenue_contribution_percentage
FROM product_sales
ORDER BY product_revenue DESC;


/* 
   16. CUSTOMER SALES RANKING
   

   Purpose:
   Rank customers according to their lifetime revenue.

   Technique:
   DENSE_RANK() assigns a rank to each customer. Customers
   with equal revenue receive the same rank, without gaps
   in the following rank values.
*/

WITH customer_sales AS (
    SELECT
        c.customer_id,
        MAX(c.first_name) AS first_name,
        MAX(c.last_name) AS last_name,
        SUM(f.net_amount) AS lifetime_revenue
    FROM warehouse.fact_sales AS f
    JOIN warehouse.dim_customer AS c
        ON f.customer_key = c.customer_key
    WHERE f.customer_key <> -1
    GROUP BY c.customer_id
)
SELECT
    customer_id,
    first_name,
    last_name,
    lifetime_revenue,
    DENSE_RANK() OVER (
        ORDER BY lifetime_revenue DESC
    ) AS customer_rank
FROM customer_sales
ORDER BY customer_rank;


/* 
   17. MONTHLY SALES BY WEBSITE
   

   Purpose:
   Compare website revenue over time.

   Analysis:
   Each month is broken down by website, allowing comparison
   of website performance across the reporting period.
*/

SELECT
    DATE_TRUNC('month', d.date_value)::DATE AS sales_month,
    w.website_name,
    COUNT(DISTINCT f.order_id) AS total_orders,
    SUM(f.net_amount) AS monthly_revenue
FROM warehouse.fact_sales AS f
JOIN warehouse.dim_datetime AS d
    ON f.date_key = d.date_key
JOIN warehouse.dim_website AS w
    ON f.website_key = w.website_key
WHERE f.website_key <> -1
GROUP BY
    DATE_TRUNC('month', d.date_value)::DATE,
    w.website_name
ORDER BY sales_month, monthly_revenue DESC;


/* 
   18. SALES RECORDS FOR A SELECTED DATE RANGE
   

   Purpose:
   Retrieve sales activity for a specific reporting period.

   Change the two dates in the WHERE clause to analyze another
   period. This query returns aggregated daily results.
*/

SELECT
    d.date_value AS sales_date,
    COUNT(DISTINCT f.order_id) AS total_orders,
    SUM(f.quantity) AS units_sold,
    SUM(f.gross_amount) AS gross_sales,
    SUM(f.discount_amount) AS total_discounts,
    SUM(f.net_amount) AS net_revenue,
    SUM(f.profit_amount) AS total_profit
FROM warehouse.fact_sales AS f
JOIN warehouse.dim_datetime AS d
    ON f.date_key = d.date_key
WHERE d.date_value BETWEEN DATE '2025-01-01'
                       AND DATE '2025-03-31'
GROUP BY d.date_value
ORDER BY sales_date;

