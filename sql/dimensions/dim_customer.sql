
-- Customer Dimension
-- Supports Slowly Changing Dimension Type 2.

CREATE TABLE IF NOT EXISTS warehouse.dim_customer (
    customer_key          SERIAL PRIMARY KEY,

    customer_id           INTEGER NOT NULL,
    customer_name         VARCHAR(200),
    email                 VARCHAR(150),
    phone                 VARCHAR(30),
    city                  VARCHAR(100),
    country               VARCHAR(100),
    gender                VARCHAR(20),
    date_of_birth         DATE,
    registration_date     DATE,

    effective_start_date  DATE NOT NULL,
    effective_end_date    DATE,
    is_current            BOOLEAN NOT NULL DEFAULT TRUE,

    CONSTRAINT chk_customer_dates
        CHECK (
            effective_end_date IS NULL
            OR effective_end_date >= effective_start_date
        )
);


-- Only one current version of each customer is allowed.
CREATE UNIQUE INDEX IF NOT EXISTS
    uq_dim_customer_current
ON warehouse.dim_customer (customer_id)
WHERE is_current = TRUE;

-- For historical lookup ad fact loadig
CREATE INDEX idx_dim_customer_history_lookup
ON warehouse.dim_customer
    (customer_id, effective_start_date DESC);
