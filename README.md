
# E-Commerce Data Warehouse

## Overview

A dimensional data warehouse designed to consolidate e-commerce sales data and support business intelligence and analytical reporting.

The project uses PostgreSQL for data storage and warehousing, and Pentaho Data Integration (PDI) 9.3 for ETL processing. It integrates customer, product, website, promotion, and sales transaction data through a structured staging and warehouse loading workflow.

The warehouse follows a Star Schema, incorporating historical customer tracking, incremental fact loading, data validation, and analytical SQL. Department-oriented Sales and Marketing data marts provide controlled access to analytical views.

---
## Architecture

![Data Warehouse Architecture](docs/images/architecture.png)

The data pipeline is organized into the following stages:

1. **Landing:** Source data is provided through CSV files representing the operational e-commerce system.
2. **Staging:** Source records are ingested into PostgreSQL staging tables while retaining the attributes required for transformation.
3. **Dimension Loading:** Dimension records are standardized, matched, and loaded into the warehouse. Historical customer changes are maintained using SCD Type 2.
4. **Fact Loading:** Incoming order lines are validated, sales measures are calculated, dimension surrogate keys are resolved, and new fact records are inserted incrementally.
5. **Staging Cleanup:** Staging data is cleared only after successful warehouse loading through the orchestration workflow.
6. **Data Marts:** Department-oriented views expose selected warehouse data for Sales and Marketing analysis.

---
## Data Warehouse Model

![Star Schema](docs/images/star_schema.png)

The warehouse follows a Star Schema, with sales transactions stored in a central fact table and descriptive attributes maintained in dimension tables.

### Fact Table

**`warehouse.fact_sales`**

The fact table stores sales transactions at the order-line level. Each record represents one product line within an order.

Key contents include:

- Order identifiers (`order_id`, `order_line_id`).
- Dimension surrogate keys.
- Quantity and unit price.
- Gross sales, discounts, and net revenue.
- Product cost and profit measures.

The combination of `order_id` and `order_line_id` uniquely identifies each fact record.

### Dimension Tables

| Dimension | Description | Loading Strategy |
|---|---|---|
| `dim_customer` | Customer attributes and historical versions | SCD Type 2 |
| `dim_product` | Product details and pricing attributes | SCD Type 1 |
| `dim_website` | Website and storefront details | SCD Type 1 |
| `dim_promotion` | Promotion and discount information | SCD Type 1 |
| `dim_datetime` | Calendar date attributes | Insert new dates |

The customer dimension maintains historical versions using effective-date tracking. Type 1 dimensions update existing records when their descriptive attributes change.

The date dimension represents calendar dates rather than individual timestamps. It uses an integer `date_key` in `YYYYMMDD` format.

For a detailed explanation of the source system, staging layer, warehouse tables, relationships, keys, and design decisions, see [Database Design](docs/database_design.md).

---
## ETL Workflow

ETL processing is divided into three Pentaho transformations coordinated by a warehouse orchestration job.

| Component | Responsibility | Documentation |
|---|---|---|
| `staging_load.ktr` | Loads landing CSV files into PostgreSQL staging tables | [Staging Load](docs/staging_load.md) |
| `dimension_load.ktr` | Loads and maintains warehouse dimension records | [Dimension Load](docs/dimension_load.md) |
| `fact_load.ktr` | Validates, transforms, and incrementally loads sales facts | [Fact Load](docs/fact_load.md) |
| `warehouse_job.kjb` | Coordinates ETL execution and staging cleanup | [Warehouse Job](docs/warehouse_job.md) |

### Key ETL Operations

- Source data type conversion and standardization.
- Required-field and business-rule validation.
- Duplicate order-line detection and prevention.
- Customer historical version lookup using effective dates.
- Dimension surrogate key resolution.
- Gross sales, discount, net sales, cost, and profit calculations.
- Incremental insertion of new fact records.
- Staging cleanup after successful warehouse loading.

Refer to the linked documents for detailed implementation logic, source mappings, validation rules, and loading strategies.

---
## Data Marts

The project includes two department-oriented data marts built on top of the central data warehouse. Each mart provides a focused view of the warehouse data, tailored to the analytical needs of a specific department.

- **Sales Mart** – Supports analysis of sales performance, product profitability, website performance, and promotion-related sales.
- **Marketing Mart** – Supports analysis of customer purchasing behaviour, customer segmentation, repeat purchases, and promotion usage.

Both data marts are implemented as PostgreSQL views within the shared `marts` schema. They expose selected data from the central warehouse without duplicating the underlying records.

Department-specific PostgreSQL roles are defined to provide access to the views intended for each department, separating departmental reporting from unrestricted warehouse access.

For details about the individual views, their design, and the access-control configuration, see [Data Marts Documentation](docs/data_marts.md).

---
## Analytical Capabilities

The project includes SQL queries demonstrating how the warehouse and departmental marts can support business analysis.

| Business Area | Analytical Focus |
|---|---|
| Sales Performance | Revenue, discounts, order volume, and sales trends |
| Product Performance | Product rankings, units sold, and profitability |
| Customer Analysis | Lifetime revenue, customer segmentation, and repeat purchases |
| Promotion Analysis | Promotion usage, customer participation, discounts, and associated revenue |
| Website Performance | Sales and profitability comparison across websites |
| Profitability | Product costs, profit, and profit margins |
| Time-Based Analysis | Monthly sales trends and revenue comparisons |

The analytical query collection demonstrates PostgreSQL features including:

- Common Table Expressions (CTEs).
- Aggregate functions and conditional expressions.
- Window functions such as `LAG()`, `RANK()`, and `DENSE_RANK()`.
- Date functions.
- Joins, subqueries, and grouped analysis.
- 
### Analytical SQL Files

The project includes general warehouse-level analytical queries as well as department-specific queries demonstrating the analytical capabilities of the Sales and Marketing data marts.

| File                                                           | Description                                                                             |
| -------------------------------------------------------------- | --------------------------------------------------------------------------------------- |
| [analytical_queries.sql](sql/analytics/analytical_queries.sql) | General analytical queries using the central warehouse fact and dimension tables.       |
| [sales_queries.sql](sql/analytics/sales_queries.sql)           | Demonstrates the analytical capabilities of the Sales Mart using its exposed views.     |
| [marketing_queries.sql](sql/analytics/marketing_queries.sql)   | Demonstrates the analytical capabilities of the Marketing Mart using its exposed views. |

---
## Repository Structure

```text
E-Commerce-Data-Warehouse/
│
├── data/                             # Source CSV files
│   ├── customers.csv                  # Customer records
│   ├── order_items.csv                # Order-line transaction records
│   ├── products.csv                   # Product details
│   ├── promotions.csv                 # Promotion records
│   └── websites.csv                   # Website information
│
├── docs/                             # Detailed implementation documentation
│   ├── images/                       # Project diagrams and visual references
│   │   ├── architecture.png           # Data warehouse architecture diagram
│   │   └── star_schema.png            # Star schema data model
|   |
│   ├── dimension_load.md              # Dimension loading logic and SCD handling
│   ├── fact_load.md                   # Fact loading, validation etc
│   ├── staging_load.md                # Source ingestion and staging implementation
│   └── warehouse_job.md               # Warehouse job orchestration and execution
│
├── Pentaho/                          # Pentaho ETL jobs and transformations
│   ├── dimension_load.ktr             # Dimension loading transformation
│   ├── fact_load.ktr                  # Fact loading transformation
│   ├── staging_load.ktr               # CSV-to-staging loading transformation
│   └── warehouse_job.kjb              # Main ETL workflow orchestration job
│
│
├── sql/                              # Database schema and SQL scripts
│   ├── analytics/
│   │   ├── analytical_queries.sql     # General warehouse-level analytical queries
│   │   ├── sales_analytics.sql        # Analytical queries using Sales Mart views
│   │   └── marketing_analytics.sql    # Analytical queries using Marketing Mart 
│   │
│   ├── dimensions/                   # Dimension table definitions
│   │   ├── dim_customer.sql           
│   │   ├── dim_datetime.sql           
|   │   ├── dim_product.sql            
|   │   ├── dim_promotion.sql          
|   │   └── dim_website.sql            
│   │
│   ├── facts/                        # Sales fact table definition
│   │   └── fact_sales.sql             
│   │
│   ├── staging/                      # Staging table definitions
│   │   └── create_staging_tables.sql  
│   |
│   ├── data_marts/                    # data marts definitions and permissions
│   │   ├── sales/
│   │   │   ├── create_sales_mart.sql
│   │   │   └── sales_roles_permissions.sql
│   │   │
│   │   └── marketing/
│   │       ├── create_marketing_mart.sql
│   │       └── marketing_roles_permissions.sql
|   |
│   └── create_schemas.sql             # Database schema creation
│
└── Readme.md                          # Project overview and documentation
```

---
## Setup and Execution

### Prerequisites

- PostgreSQL
- Pentaho Data Integration 9.3
- Python 3.x

### Configure the Database Connection

Configure the PostgreSQL connection in Pentaho using the connection name:

`ecommerce_dw`

The transformations use the following connection parameters:

```text
PG_HOST
PG_PORT
PG_DATABASE
PG_USER
PG_PASSWORD
```

### Execution Sequence

The warehouse workflow follows this sequence:

1. Create the required PostgreSQL schemas and tables.
2. Load the source CSV files into staging.
3. Execute dimension loading.
4. Execute fact loading.
5. Clear staging data after successful completion.

The `warehouse_job.kjb` job coordinates the ETL transformations and cleanup process.

After the warehouse is populated, execute the mart creation and permission scripts to expose the departmental views.

---
## Design Considerations

- The fact table grain is one record per order line.
- Customer history is maintained using SCD Type 2.
- Product, website, and promotion dimensions use SCD Type 1.
- Fact loading is incremental and retains previously loaded records.
- The combination of `order_id` and `order_line_id` enforces fact-level uniqueness.
- Missing dimension references are assigned the unknown surrogate key `-1`.
- The date dimension represents calendar dates rather than individual timestamps.
- Staging cleanup occurs only after successful warehouse loading.
- Departmental marts expose selected warehouse data through logical views.
