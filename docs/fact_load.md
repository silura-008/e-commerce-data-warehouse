
# Fact Loading

## 1. Overview

The `fact_load.ktr` transformation loads sales transaction records from `staging.order_items` into `warehouse.fact_sales`.

The fact table follows a transaction-level grain, where each row represents one product line within an order.

The transformation performs the following operations:

- Validates incoming order-line records.
- Converts staging values into their appropriate PostgreSQL data types.
- Calculates sales measures.
- Resolves dimension surrogate keys.
- Prevents previously loaded order lines from being inserted again.
- Inserts new records into the fact table.

The loading process is incremental. Existing fact records are retained, and only new order lines are inserted.

## 2. Data Preparation

Incoming records are read from `staging.order_items`, where source values are stored as `TEXT`.

The transformation converts the required values into their corresponding data types, including:

- Order and dimension identifiers into `INTEGER`.
- Quantity into `INTEGER`.
- Price and discount values into `NUMERIC`.
- Order timestamps into `TIMESTAMP`.

Required identifiers, timestamps, quantity, and unit price are checked for missing values before processing.

## 3. Order-Line Identification and Duplicate Prevention

The fact table uses the combination of `order_id` and `order_line_id` to uniquely identify an order line.

This combination acts as the business-level identifier for each fact record.

For example:

| order_id | order_line_id | Description |
|---:|---:|---|
| 5001 | 1 | First product line in order 5001 |
| 5001 | 2 | Second product line in order 5001 |
| 5002 | 1 | First product line in order 5002 |

Although the first two records share the same `order_id`, their different `order_line_id` values identify separate order lines.

The combination is enforced through a unique constraint on the fact table:

`UNIQUE (order_id, order_line_id)`

During loading:

1. The incoming order-line records are prepared for insertion.
2. Each record is inserted using its `order_id` and `order_line_id`.
3. PostgreSQL checks the combination against the existing unique constraint.
4. If the combination does not already exist, the record is inserted.
5. If the combination already exists, the insertion is skipped.

The transformation uses `ON CONFLICT DO NOTHING` to prevent duplicate fact records.

This makes the incremental loading process safe to rerun without inserting previously loaded order lines again.

Existing fact records are not overwritten or updated.

## 4. Dimension Key Resolution

The fact table stores dimension surrogate keys rather than source-system business identifiers.

Therefore, each incoming order line must be matched against the corresponding warehouse dimension records.

The transformation resolves all five dimension keys using the following matching logic:

| Fact foreign key | Dimension table | Matching condition                                |
| ---------------- | --------------- | ------------------------------------------------- |
| `website_key`    | `dim_website`   | `website_id`                                      |
| `customer_key`   | `dim_customer`  | `customer_id` and effective dates                 |
| `product_key`    | `dim_product`   | `product_id`                                      |
| `date_key`       | `dim_datetime`  | Matches `order_timestamp::DATE` with `date_value` |
| `promotion_key`  | `dim_promotion` | `promotion_id`                                    |

### Customer Dimension Lookup

Customer lookup requires additional handling because the customer dimension uses SCD Type 2.

The transformation matches the incoming `customer_id` and checks the order date against the customer's effective date range.

The matching conditions are:

- Order date must be greater than or equal to `effective_start_date`.
- Order date must be earlier than `effective_end_date`, or the end date must be `NULL`.

This ensures that the fact record references the customer version that was valid when the order occurred, rather than automatically referencing the latest customer version.

### Missing Dimension References

If a dimension lookup does not find a matching record, the transformation assigns the corresponding special surrogate key `-1`.

This applies to all five dimension references and ensures that the fact table receives valid foreign key values.

## 5. Sales Measure Calculation

After preparing the incoming order-line records, the transformation calculates the measures required by the fact table.

### 5.1 Gross Amount

Gross amount represents the total value before applying discounts.

`gross_amount = quantity × unit_price`

### 5.2 Discount Amount

The discount calculation depends on the source `discount_type`.

- **Percentage discount:** Calculates the specified percentage of the gross amount.
- **Fixed discount:** Uses the supplied discount amount for the order line.
- **No discount:** Uses zero when the discount value is missing or zero.

The calculated discount is rounded to two decimal places.

### 5.3 Net Amount

Net amount represents the final sales value after applying the discount.

`net_amount = gross_amount - discount_amount`

### 5.4 Cost Amount

Cost amount represents the total product cost for the order line.

`cost_amount = unit_cost × quantity`

The `unit_cost` is retrieved from `warehouse.dim_product`.

If the product cost is unavailable, the cost amount remains `NULL`.

### 5.5 Profit Amount

Profit represents the difference between net sales and product cost.

`profit_amount = net_amount - cost_amount`

If the product cost is unavailable, profit amount also remains `NULL`.

## 6. Data Validation

Before inserting records into the fact table, the transformation performs validation checks on the prepared order lines.

The checks include:

- Required order identifiers, timestamps, quantity, and unit price must be present.
- Quantity must be greater than zero.
- Unit price must not be negative.
- Gross amount must not be negative.
- Discount amount must be valid and non-negative.
- Discount amount must not exceed gross amount.
- Net amount must not be negative.

The calculated `net_amount` is also compared against the source `line_total` when the latter is available.

A difference greater than `0.01` causes the fact-loading operation to fail.

If a validation check fails, the transformation raises an error instead of proceeding with the fact insertion.

## 7. Fact Table Insertion

After successful preparation, dimension lookups, measure calculations, and validation:

1. The resolved dimension surrogate keys are selected.
2. The calculated sales measures are selected.
3. The order identifiers are retained as degenerate dimensions in the fact table.
4. New order-line records are inserted into `warehouse.fact_sales`.
5. Existing order lines are skipped through the unique constraint and conflict-handling logic.

The transformation does not truncate or reload the fact table.

## 8. Execution and Database Connection

The transformation uses the PostgreSQL connection `ecommerce_dw`.

Connection details are supplied through environment variables:

- `PG_HOST`
- `PG_PORT`
- `PG_DATABASE`
- `PG_USER`
- `PG_PASSWORD`

The transformation executes its validation and insertion logic within a single PostgreSQL DO statement. If a validation check fails, the operation raises an exception and the transaction is rolled back, preventing a partial fact load.

## 9. Execution Requirements and Scope

- `staging_load.ktr` must run before fact loading.
- `dimension_load.ktr` must run before fact loading so that the required dimension records are available.
- The warehouse fact and dimension tables must already exist.
- The fact table must have a unique constraint on `(order_id, order_line_id)`.
- The transformation processes incoming order lines incrementally.
- Existing fact records are not updated or deleted.
- Staging cleanup is handled by the orchestration job after successful warehouse loading.
