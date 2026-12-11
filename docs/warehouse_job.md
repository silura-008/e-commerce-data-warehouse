# Warehouse Job Orchestration

## 1. Overview

The `warehouse_job.kjb` file is the main orchestration job for the e-commerce data warehouse. It coordinates the staging, dimension, and fact loading transformations and performs staging cleanup after the warehouse load completes successfully.

The job separates orchestration from transformation logic: each `.ktr` file performs a specific part of the ETL process, while the `.kjb` controls the execution order and handles success or failure paths.

## 2. Execution Workflow

The job executes the following steps sequentially:

1. **Load Staging — `staging_load.ktr`**
   - Reads the daily `order_items.csv` file and the available dimension source files.
   - Loads the source data into the corresponding tables in the `staging` schema.
   - The sales file is required; dimension files may be absent when there are no dimension changes to load.

2. **Load Dimensions — `dimension_load.ktr`**
   - Creates the special dimension records if they do not already exist.
   - Loads and updates the Type 1 dimensions: website, product, and promotion.
   - Maintains customer history using Slowly Changing Dimension Type 2 logic.
   - Adds new date-time dimension records for timestamps found in the staged sales data.

3. **Load Facts — `fact_load.ktr`**
   - Validates the staged sales records and converts source values to the required data types.
   - Resolves dimension surrogate keys, including the historically correct customer key based on the sale date.
   - Calculates sales measures and inserts new fact rows.
   - Uses the order ID and order-line ID combination to identify an already-loaded sales line.

4. **Cleanup Staging**
   - Runs only after the fact-loading transformation succeeds.
   - Truncates the five staging tables: `customers`, `products`, `websites`, `promotions`, and `order_items`.
   - Does not truncate or delete data from the warehouse dimensions or fact table.

5. **Success**
   - The job reaches the success entry after staging cleanup completes successfully.

## 3. Failure Handling

Each transformation has a success path to the next step and a failure path to the job's abort entry.

If staging loading, dimension loading, fact loading, or staging cleanup fails:

- The job stops and reports failure.
- Later steps are not executed.
- Staging cleanup is not run when an earlier transformation fails, so the staged batch remains available for investigation and recovery.

If cleanup itself fails, the job also reports failure. Some or all staging data may remain, depending on the database outcome.

**Recovery consideration:** Because staging tables are retained after a failed run, do not blindly rerun the staging-load transformation on top of the retained batch. First inspect the staging tables and determine whether the failed batch should be reused or cleared and reloaded. The staging Table Output steps are not configured to truncate their target tables automatically.

## 4. Execution Order

```text
START
  |
  v
Load Staging (staging_load.ktr)
  | success                 | failure
  v                         v
Load Dimensions          ABORT
  | success                 ^
  v                         |
Load Facts                 |
  | success                 | failure
  v                         |
Cleanup Staging ------------+
  | success                 | failure
  v                         v
SUCCESS                   ABORT
```

The job waits for each transformation to finish before starting the next one. The transformations are therefore executed sequentially, not in parallel.

## 5. Database Connection and Variables

The job uses the PostgreSQL connection named `ecommerce_dw`. Connection settings are supplied through variables:

| Variable | Purpose |
|---|---|
| `PG_HOST` | PostgreSQL server host |
| `PG_PORT` | PostgreSQL server port |
| `PG_DATABASE` | Database name |
| `PG_USER` | Database username |
| `PG_PASSWORD` | Database password |
| `PROJECT_DIR` | Project root directory used to locate the transformation files |

These variables must be available to the Pentaho execution environment, for example through `kettle.properties` or environment configuration. Keep credentials out of source control.

The job expects the three transformation files to be located in:

```text
${PROJECT_DIR}/pentaho/
```


## 6. Scope

The orchestration job is responsible for sequencing the ETL transformations, directing execution to success or failure handling, and clearing temporary staging data after a successful warehouse load. It does not generate source CSV files, define the recurring schedule, or implement the detailed transformation logic contained in the individual `.ktr` files.
