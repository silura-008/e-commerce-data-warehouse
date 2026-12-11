
# Dimension Loading

## 1. Overview

The `dimension_load.ktr` transformation loads and maintains the dimension tables in the data warehouse using records from the staging schema.

The process includes data standardization, data-type conversion, record matching, change detection, and dimension loading.

The following loading strategies are used:

| Dimension | Loading strategy |
|---|---|
| `dim_customer` | SCD Type 2 |
| `dim_product` | SCD Type 1 |
| `dim_website` | SCD Type 1 |
| `dim_promotion` | SCD Type 1 |
| `dim_datetime` | Insert-only |

## 2. Data Preparation

Before loading, incoming staging records undergo basic preparation:

- Leading and trailing whitespace is removed.
- String values are standardized using appropriate uppercase and lowercase conversions.
- Related fields are combined where required, such as first name and last name into a single customer name.
- Source values stored as `TEXT` are converted into their corresponding PostgreSQL data types, such as `INTEGER`, `NUMERIC`, `DATE`, and `TIMESTAMP`.

The prepared records are then used for matching and comparison with existing warehouse records.

## 3. Special Dimension Records

The transformation first ensures that a special record with surrogate key `-1` exists in each dimension table.

These records act as default references for missing or unavailable dimension values and ensure that fact-table foreign key relationships can be maintained.

They are inserted only if they do not already exist.

## 4. Customer Dimension – SCD Type 2

The customer dimension uses Slowly Changing Dimension Type 2 to preserve historical changes to customer information.

### 4.1 Record Identification

Each customer is identified using `customer_id`, which acts as the business key.

The transformation checks whether the incoming `customer_id` already exists among the current records in `warehouse.dim_customer`.

- If no matching `customer_id` exists, the record represents a new customer and is inserted.
- If a matching `customer_id` exists, the incoming customer attributes are compared with the existing current record.

The `customer_key` is a separate warehouse-generated surrogate key. It identifies an individual customer version rather than the customer itself.

### 4.2 Change Detection

For an existing customer, the transformation compares the incoming values against the corresponding attributes in the current warehouse record.

The tracked attributes are:

- Customer name
- Email
- Phone
- City
- Country
- Gender
- Date of birth
- Registration date

The comparison is performed after standardization and data-type conversion.

If all tracked attributes match, the existing dimension record remains unchanged.

If at least one tracked attribute differs, the transformation identifies the customer record as changed and creates a new historical version.

### 4.3 Applying SCD Type 2

When a customer change is detected:

1. The existing current record is identified using `customer_id`.
2. The existing record is marked as historical by setting `is_current = FALSE`.
3. Its `effective_end_date` is updated using the incoming record's `updated_at` date.
4. A new record is inserted with the same `customer_id`.
5. The new record receives a newly generated `customer_key`.
6. The new record is marked as current using `is_current = TRUE`.
7. Its `effective_start_date` is set to the incoming record's `updated_at` date, and `effective_end_date` remains `NULL`.

For an initially inserted customer, `created_at` is used as the effective start date, with `registration_date` and the current date as fallbacks.

### 4.4 Example

When a customer's city changes, the previous version is retained and a new version is created.

| customer_key | customer_id | city  | effective_start_date | effective_end_date | is_current |
| -----------: | ----------: | ----- | -------------------- | ------------------ | ---------- |
|            1 |         101 | Paris | 2025-03-10           | 2026-12-05         | FALSE      |
|            8 |         101 | peru  | 2026-12-05           | NULL               | TRUE       |

Both records represent the same customer (`customer_id = 101`), but each has a different surrogate key because they represent different historical versions.

Effective date ranges follow an end-exclusive convention: the previous version's end date is equal to the new version's start date.

## 5. Product, Website and Promotion Dimensions – SCD Type 1

The product, website, and promotion dimensions use Slowly Changing Dimension Type 1.

Each dimension has a business key that uniquely identifies its source entity:

| Dimension | Business key |
|---|---|
| `dim_product` | `product_id` |
| `dim_website` | `website_id` |
| `dim_promotion` | `promotion_id` |

The loading process works as follows:

1. The incoming records are matched against their respective warehouse dimension tables using the business key.
2. If the business key does not exist in the warehouse dimension, the record is considered new and inserted with a generated surrogate key.
3. If the business key already exists, the incoming attributes are compared against the corresponding stored attributes.
4. If any attribute differs, the existing warehouse record is updated with the incoming values.
5. If the attributes are unchanged, no update is performed.

Unlike SCD Type 2, SCD Type 1 overwrites changed attribute values in the existing record. Previous versions are not retained.


## 6. Date Dimension – Insert-Only

The date dimension is populated using the `order_timestamp` values from `staging.order_items`. Although the source contains full timestamps, the dimension maintains records at the calendar-date level rather than the individual timestamp level.

The transformation performs the following operations:

1. Extracts the incoming order timestamps from staging.
2. Converts the timestamp values into PostgreSQL `DATE` values, discarding the time portion.
3. Selects distinct calendar dates within the incoming batch, ensuring that multiple orders on the same date produce only one date record.
4. Derives the corresponding calendar attributes, including year, quarter, month, month name, day, and weekday.
5. Generates a numeric date key in `YYYYMMDD` format. For example, December 7, 2026, produces `20261207`.
6. Checks whether the generated date key already exists in `warehouse.dim_datetime`.
7. Inserts only dates that do not already exist in the dimension.

The `date_key` acts as the primary key and uniquely identifies each calendar date. Unlike the other dimensions, it is derived directly from the calendar date rather than generated using a sequence.

The special record with key `-1` represents an unknown or unavailable date.

Multiple sales occurring on the same calendar date share the same date dimension record, regardless of their individual order timestamps.

## 7. Execution Order

The transformation executes the following operations sequentially:

1. Ensure special dimension records exist.
2. Load and maintain the customer dimension using SCD Type 2.
3. Load and maintain product, website, and promotion dimensions using SCD Type 1.
4. Populate the date dimension using distinct calendar dates extracted from order timestamps.

## 8. Database Connection

The transformation uses the PostgreSQL connection `ecommerce_dw`.

Connection details are supplied through environment variables:

- `PG_HOST`
- `PG_PORT`
- `PG_DATABASE`
- `PG_USER`
- `PG_PASSWORD`

## 9. Execution Requirements and Scope

- The staging tables must be populated by `staging_load.ktr` before this transformation runs.
- The warehouse schemas and dimension tables must already exist.
- Dimension source data is optional when no new or changed dimension data is available.
- The order_items staging table supplies the order timestamps used to identify and populate distinct calendar dates in the date dimension.
- Fact-table loading is handled separately by `fact_load.ktr`.
- Staging cleanup is handled by the orchestration job after successful warehouse loading.
