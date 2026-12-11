
-- Promotion Dimension

CREATE TABLE IF NOT EXISTS warehouse.dim_promotion (
    promotion_key   SERIAL PRIMARY KEY,

    promotion_id    INTEGER NOT NULL UNIQUE,
    promotion_name  VARCHAR(150),
    coupon_code     VARCHAR(50),
    discount_type   VARCHAR(30),
    discount_value  NUMERIC(10,2),
    start_date      DATE,
    end_date        DATE
);
