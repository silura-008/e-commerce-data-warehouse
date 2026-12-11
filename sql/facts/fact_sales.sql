
-- SALES FACT TABLE
-- Grain:  One row per product line in an order.

CREATE TABLE IF NOT EXISTS warehouse.fact_sales (
    sales_key       SERIAL PRIMARY KEY,

    -- Degenerate dimensions
    order_id        INTEGER NOT NULL,
    order_line_id   INTEGER NOT NULL,

    -- Dimension foreign keys
    website_key     INTEGER NOT NULL
        REFERENCES warehouse.dim_website(website_key),

    customer_key    INTEGER NOT NULL
        REFERENCES warehouse.dim_customer(customer_key),

    product_key     INTEGER NOT NULL
        REFERENCES warehouse.dim_product(product_key),

    date_key        INTEGER NOT NULL
        REFERENCES warehouse.dim_datetime(date_key),

    promotion_key   INTEGER NOT NULL
        REFERENCES warehouse.dim_promotion(promotion_key),

    -- Fact measures
    quantity        INTEGER NOT NULL,
    unit_price      NUMERIC(12,2) NOT NULL,
    gross_amount    NUMERIC(12,2) NOT NULL,
    discount_amount NUMERIC(12,2) DEFAULT 0,
    net_amount      NUMERIC(12,2) NOT NULL,
    cost_amount     NUMERIC(12,2),
    profit_amount   NUMERIC(12,2),

    CONSTRAINT uq_fact_order_line
        UNIQUE (order_id, order_line_id),

    CONSTRAINT chk_fact_quantity
        CHECK (quantity > 0),

    CONSTRAINT chk_fact_amounts
        CHECK (
            unit_price >= 0
            AND gross_amount >= 0
            AND discount_amount >= 0
            AND net_amount >= 0
        )
);
