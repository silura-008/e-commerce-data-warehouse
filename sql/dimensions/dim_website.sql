
-- Website Dimension

CREATE TABLE IF NOT EXISTS warehouse.dim_website (
    website_key   SERIAL PRIMARY KEY,
    website_id    INTEGER NOT NULL UNIQUE,
    website_name  VARCHAR(100) NOT NULL,
    domain        VARCHAR(150),
    region        VARCHAR(100),
    currency      VARCHAR(10)
);
