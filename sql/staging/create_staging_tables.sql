-- STAGING TABLES
-- Raw source data is initially stored as TEXT.
-- This allows invalid values to be captured and handled during ETL rather than rejected during CSV loading.


-- Customer source data
CREATE TABLE IF NOT EXISTS staging.customers (
    customer_id       TEXT,
    first_name        TEXT,
    last_name         TEXT,
    email             TEXT,
    phone             TEXT,
    city              TEXT,
    country_code      TEXT,
    gender            TEXT,
    date_of_birth     TEXT,
    registration_date TEXT,
    account_status    TEXT,
    created_at        TEXT,
    updated_at        TEXT
);


-- Product source data
CREATE TABLE IF NOT EXISTS staging.products (
    product_id       TEXT,
    product_name     TEXT,
    category         TEXT,
    subcategory      TEXT,
    brand            TEXT,
    unit_cost        TEXT,
    selling_price    TEXT,
    weight_kg        TEXT,
    stock_quantity   TEXT,
    product_status   TEXT,
    created_at       TEXT,
    updated_at       TEXT
);


-- Website source data
CREATE TABLE IF NOT EXISTS staging.websites (
    website_id      TEXT,
    website_name    TEXT,
    domain          TEXT,
    region          TEXT,
    currency        TEXT,
    status          TEXT,
    created_at      TEXT
);


-- Promotion source data
CREATE TABLE IF NOT EXISTS staging.promotions (
    promotion_id    TEXT,
    promotion_name  TEXT,
    coupon_code     TEXT,
    discount_type   TEXT,
    discount_value  TEXT,
    start_date      TEXT,
    end_date        TEXT,
    campaign_status TEXT
);


-- Order item source data
CREATE TABLE IF NOT EXISTS staging.order_items (
    order_id         TEXT,
    order_line_id    TEXT,
    customer_id      TEXT,
    product_id       TEXT,
    website_id       TEXT,
    promotion_id     TEXT,
    order_timestamp  TEXT,
    quantity         TEXT,
    unit_price       TEXT,
    discount_value   TEXT,
    discount_type    TEXT,
    line_total       TEXT,
    payment_method   TEXT,
    payment_status   TEXT,
    shipping_status  TEXT,
    shipping_address TEXT,
    order_status     TEXT,
    customer_notes   TEXT,
    created_at       TEXT,
    updated_at       TEXT
);
