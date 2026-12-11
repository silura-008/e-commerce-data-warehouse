
-- Date-Time Dimension

CREATE TABLE IF NOT EXISTS warehouse.dim_datetime (
    date_key     INTEGER PRIMARY KEY,
    date_value   DATE UNIQUE,
    year         INTEGER,
    quarter      INTEGER,
    month        INTEGER,
    month_name   VARCHAR(20),
    day          INTEGER,
    weekday      VARCHAR(20)
);