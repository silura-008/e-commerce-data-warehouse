-- Marketing Mart Permissions

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_roles
        WHERE rolname = 'marketing_analyst'
    ) THEN
        CREATE ROLE marketing_analyst NOLOGIN;
    END IF;
END
$$;


-- Allow access to the mart schema.

GRANT USAGE ON SCHEMA marts
TO marketing_analyst;


-- Grant read-only access to approved Marketing Mart views.

GRANT SELECT ON
    marts.customer_analytics,
    marts.customer_segments,
    marts.repeat_customer_analysis,
    marts.promotion_analysis
TO marketing_analyst;