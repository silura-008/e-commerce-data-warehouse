-- Sales Mart Permissions

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_roles
        WHERE rolname = 'sales_analyst'
    ) THEN
        CREATE ROLE sales_analyst NOLOGIN;
    END IF;
END
$$;


-- Allow access to the mart schema.

GRANT USAGE ON SCHEMA marts
TO sales_analyst;


-- Grant read-only access to approved Sales Mart views.

GRANT SELECT ON
    marts.sales_performance,
    marts.product_performance,
    marts.website_performance,
    marts.promotion_performance
TO sales_analyst;