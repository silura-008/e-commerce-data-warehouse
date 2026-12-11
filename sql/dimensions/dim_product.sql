
-- Product Dimension

CREATE TABLE IF NOT EXISTS warehouse.dim_product (
    product_key    SERIAL PRIMARY KEY,
    product_id     INTEGER NOT NULL UNIQUE,
    product_name   VARCHAR(150) NOT NULL,
    category       VARCHAR(100),
    subcategory    VARCHAR(100),
    brand          VARCHAR(100),
    unit_cost      NUMERIC(12,2)
);
