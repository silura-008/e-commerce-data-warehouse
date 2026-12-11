
# Staging Load Transformation

## 1. Overview

`staging_load.ktr` is responsible for loading incoming e-commerce source data from CSV files into the PostgreSQL staging schema.

It is the first transformation in the ETL workflow. It performs raw data ingestion without applying business transformations or modifying warehouse dimensions and facts.

**Target version:** Pentaho Data Integration (PDI) 9.3

## 2. Source Files and Target Tables

The transformation contains five independent CSV-to-database pipelines.

| Source CSV | Target staging table | Requirement |
|---|---|---|
| `customers.csv` | `staging.customers` | Optional |
| `products.csv` | `staging.products` | Optional |
| `websites.csv` | `staging.websites` | Optional |
| `promotions.csv` | `staging.promotions` | Optional |
| `order_items.csv` | `staging.order_items` | Required |

The files are stored in the project's `data/` directory.

## 3. Transformation Workflow

Each pipeline follows the same process:

1. **CSV Input:** Reads the source file, skips its header row, and extracts the configured fields.
2. **Table Output:** Inserts the extracted records into the corresponding PostgreSQL staging table using explicit column mappings.

The transformation uses five such pipelines, one for each source table. They operate independently.

Optional dimension files are skipped when unavailable. The daily sales file is mandatory; its absence causes the transformation to fail.

## 4. CSV Configuration

All CSV input steps use the following settings:

| Setting | Value |
|---|---|
| Delimiter | Semicolon (`;`) |
| Text enclosure | Double quotation mark (`"`) |
| Encoding | UTF-8 |
| Header row | Enabled |
| Field data type | String |
| Input row limit | Unlimited |

All fields are initially read as strings to preserve source values for subsequent validation and transformation.

## 5. PostgreSQL Connection

The transformation uses a database connection named `ecommerce_dw`.

Connection properties are supplied through Pentaho variables:

| Variable | Description | Example |
|---|---|---|
| `PG_HOST` | Database hostname | `localhost` |
| `PG_PORT` | PostgreSQL port | `5432` |
| `PG_DATABASE` | Database name | `ecommerce_dw` |
| `PG_USER` | Database username | `postgres` |
| `PG_PASSWORD` | Database password | Configured password |

The database user must have permission to insert records into the staging tables.

## 6. Project Directory Configuration

The `PROJECT_DIR` variable specifies the absolute path to the project root.

Expected structure:

```text
ecommerce-data-warehouse/
├── data/
│   ├── customers.csv
│   ├── products.csv
│   ├── websites.csv
│   ├── promotions.csv
│   └── order_items.csv
└── pentaho/
    └── staging_load.ktr
```

The transformation uses `${PROJECT_DIR}/data/` to locate the source files.

## 7. Database Output Settings

The staging tables must exist before execution and have columns compatible with the transformation's field mappings.

## 8. Execution and Expected Output

The transformation is executed as the first stage of the warehouse ETL workflow.

After successful execution:

- Available dimension records are loaded into their respective staging tables.
- Daily sales records are loaded into `staging.order_items`.
- Source values remain untransformed and ready for downstream processing.

The staging data is subsequently consumed by:

1. `dimension_load.ktr` — maintains warehouse dimensions.
2. `fact_load.ktr` — validates, transforms, and incrementally loads sales.

Staging cleanup is handled by the orchestration job (`warehouse_job.kjb`) after successful warehouse loading.

## 9. Scope

**Handled by this transformation:**
- CSV ingestion.
- Optional dimension-file handling.
- Raw data loading into PostgreSQL staging tables.

**Not handled here:**
- Data cleansing and business validation.
- Duplicate detection.
- Dimension surrogate key generation.
- Customer SCD Type 2 processing.
- Fact calculations and incremental loading.
- Staging cleanup.

These operations belong to the subsequent ETL stages.
