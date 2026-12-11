
# Data Marts

## Overview

The data marts layer provides department-specific access to analytical data stored in the central data warehouse.

It separates data consumption from the underlying warehouse structures by exposing selected data through dedicated views. Each department receives access to the information required for its analytical activities through PostgreSQL roles and permissions.

The implementation includes two data marts:

- **Sales Mart:** Supports sales performance and profitability analysis.
- **Marketing Mart:** Supports customer behaviour, segmentation and promotion analysis.

Both marts are implemented using PostgreSQL views over the existing warehouse fact and dimension tables. This avoids duplicating warehouse data while providing department-oriented access.

The data marts operate as a separate access layer above the central warehouse.

```text
              Data Warehouse
              /             \
             /               \
            v                 v
       Sales Mart        Marketing Mart
            |                 |
            v                 v
      Sales Analysts    Marketing Analysts
```

The warehouse remains the central storage layer containing integrated fact and dimension data. The marts expose selected information through views designed around departmental requirements.

## Sales Mart

### Purpose

The Sales Mart provides data for monitoring sales performance, evaluating product performance and analysing revenue and profitability.

It exposes sales measures alongside relevant dimension references and descriptive attributes, allowing analysts to identify products, websites and promotions without querying the underlying warehouse tables directly.

### Views

| View | Description |
|---|---|
| `sales_performance` | Detailed sales records, including quantities, revenue, discounts, costs and profits. |
| `product_performance` | Aggregated sales volume, revenue and profitability by product. |
| `website_performance` | Sales and profitability metrics grouped by website. |
| `promotion_performance` | Promotion-related sales, discounts, revenue and profit. |

### Available Measures

- Gross revenue
- Discount amount
- Net revenue
- Cost amount
- Profit amount
- Profit margin
- Total orders
- Units sold

### Access

The `sales_analyst` PostgreSQL role provides read-only access to the Sales Mart views.

Users assigned to this role can query the approved Sales Mart views but are not intended to receive direct access to the underlying warehouse tables.

## Marketing Mart

### Purpose

The Marketing Mart provides data for understanding customer purchasing behaviour, identifying customer segments and evaluating promotion performance.

It focuses on customer-level analytical information while excluding direct customer contact information such as names, email addresses, phone numbers and physical addresses.

### Views

| View | Description |
|---|---|
| `customer_analytics` | Customer-level purchasing statistics, including lifetime revenue, order count and purchase dates. |
| `customer_segments` | Groups customers according to lifetime revenue thresholds. |
| `repeat_customer_analysis` | Identifies customers with multiple orders and provides their purchasing statistics. |
| `promotion_analysis` | Measures promotion usage, customer participation, discounts and resulting revenue. |

### Available Measures

- Total orders
- Total units purchased
- Lifetime revenue
- Average order value
- First purchase date
- Latest purchase date
- Customer segment
- Promotion usage
- Total discounts
- Net revenue

### Customer History

The customer dimension uses Slowly Changing Dimension Type 2 (SCD Type 2), meaning a business customer can have multiple historical dimension records.

Customer-level views group records using the business `customer_id` rather than the dimension's surrogate `customer_key`. This combines historical versions of the same customer into a single analytical record.

The same business customer identification approach is used in promotion analysis to avoid counting historical dimension versions as separate customers.

### Customer Segmentation

The `customer_segments` view classifies customers based on lifetime revenue.

| Segment | Lifetime Revenue |
|---|---:|
| High Value | 1,000 or more |
| Medium Value | 500 to below 1,000 |
| Low Value | Below 500 |

These thresholds represent configurable business rules and can be adjusted according to segmentation requirements.

### Access

The `marketing_analyst` PostgreSQL role provides read-only access to the Marketing Mart views.

The views expose purchasing and promotional information without exposing direct customer contact details.

## Access Control and Permissions

PostgreSQL Role-Based Access Control (RBAC) is used to manage access to the data marts.

Each department has a dedicated group role:

| Role | Access |
|---|---|
| `sales_analyst` | Sales Mart views |
| `marketing_analyst` | Marketing Mart views |

The roles are created with `NOLOGIN`, meaning they serve as permission groups rather than individual database accounts.

Database users are assigned to the appropriate group role to inherit its privileges.

### Permission Model

- `USAGE` on the `marts` schema allows a role to access objects within that schema.
- `SELECT` grants read-only access to approved views.
- No `INSERT`, `UPDATE` or `DELETE` privileges are granted through the department roles.
- Department access is granted explicitly to individual views.
- Access to underlying warehouse tables is managed separately through database privileges and role membership.

This approach keeps departmental permissions separate and avoids granting unnecessary access to the central warehouse.

## Implementation

The data marts and their permissions are maintained through separate SQL scripts.

```text
sql/
└── data_marts/
    ├── sales/
    │   ├── create_sales_mart.sql
    │   └── sales_roles_permissions.sql
    │
    └── marketing/
        ├── create_marketing_mart.sql
        └── marketing_roles_permissions.sql
```

### Script Responsibilities

| Script                            | Responsibility                                                          |
| --------------------------------- | ----------------------------------------------------------------------- |
| `create_sales_mart.sql`           | Creates the Sales Mart views.                                           |
| `sales_roles_permissions.sql`     | Creates the Sales analyst role and grants access to approved views.     |
| `create_marketing_mart.sql`       | Creates the Marketing Mart views.                                       |
| `marketing_roles_permissions.sql` | Creates the Marketing analyst role and grants access to approved views. |

### Execution Order

The SQL scripts are executed after the warehouse schemas and tables have been created.

1. Execute `create_sales_mart.sql`.
2. Execute `create_marketing_mart.sql`.
3. Execute `sales_roles_permissions.sql`.
4. Execute `marketing_roles_permissions.sql`.

The scripts should be executed using a database account with the necessary privileges to create views, access warehouse tables and manage roles and permissions.

## Analytical Queries

These queries demonstrate how departmental analysts can use the exposed views to answer business questions without directly querying the underlying warehouse tables.

| File                                                                | Description                                                                                                                            |
| ------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------- |
| [sales_analytics.sql](../sql/analytics/sales_analytics.sql)         | Demonstrates sales trend analysis, product profitability, website performance and promotion performance using Sales Mart views.        |
| [marketing_analytics.sql](../sql/analytics/marketing_analytics.sql) | Demonstrates customer segmentation, customer value analysis, repeat purchasing and promotion effectiveness using Marketing Mart views. |

The general warehouse-level analytical queries are maintained separately in [analytical_queries.sql](../sql/analytics/analytical_queries.sql) under the `sql/analytics/` directory along with these scripts.

## Design Considerations

- **Departmental separation:** Each mart exposes data according to a specific department's analytical requirements.
- **Centralised storage:** The warehouse remains the authoritative source of analytical data.
- **Reduced duplication:** Views expose warehouse data without maintaining separate copies of the underlying records.
- **Access control:** PostgreSQL roles and explicit privileges restrict access to approved departmental views.
- **Data minimisation:** The Marketing Mart excludes direct customer contact information that is not required for its analytical use cases.
- **Maintainability:** Mart creation and permission configuration are maintained in separate SQL scripts.
- **Extensibility:** Additional department-specific marts can be introduced as business requirements expand.
