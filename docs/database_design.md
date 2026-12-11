
# Database Design

## 1. Overview

This project implements an e-commerce data warehouse using PostgreSQL and Pentaho Data Integration (PDI).

The database design follows a layered approach:

1. **Source System** – Simulated operational e-commerce data.
2. **Staging Layer** – Temporary storage for extracted source records.
3. **Data Warehouse** – Central dimensional model for analytical reporting.
4. **Data Marts** – Department-oriented views for Sales and Marketing analysis.

The warehouse uses a Star Schema, with `fact_sales` at its centre and five surrounding dimensions.

The design supports incremental data loading, data validation, historical customer tracking, duplicate prevention and analytical reporting.

---

## 2. Source System Design

### 2.1 Overview

The source system represents a simulated e-commerce application where customers place orders through different websites.

Each order can contain multiple products, and individual product lines may be associated with promotions.

The source system consists of five operational tables, represented by five CSV files.

| Source table | Purpose |
|---|---|
| `customers` | Customer registration and profile information |
| `products` | Product catalogue and pricing information |
| `websites` | E-commerce websites and storefronts |
| `promotions` | Promotional campaigns and discount details |
| `order_items` | Individual products purchased within orders |

The `order_items` table is the primary transactional source. Each record represents one product line within an order.

### 2.2 Source Table Structure

#### customers

Stores customer registration and profile information.

| Column | Purpose |
|---|---|
| `customer_id` | Business identifier |
| `first_name` | Customer first name |
| `last_name` | Customer last name |
| `email` | Customer email address |
| `phone` | Contact information |
| `city` | Customer city |
| `country_code` | Country identifier |
| `gender` | Customer attribute |
| `date_of_birth` | Customer date of birth |
| `registration_date` | Customer registration date |
| `account_status` | Current account status |
| `created_at` | Source record creation timestamp |
| `updated_at` | Source record modification timestamp |

#### products

Stores product catalogue and pricing information.

| Column | Purpose |
|---|---|
| `product_id` | Business identifier |
| `product_name` | Product name |
| `category` | Product category |
| `subcategory` | Product subcategory |
| `brand` | Product brand |
| `unit_cost` | Product cost |
| `selling_price` | Listed selling price |
| `weight_kg` | Product weight |
| `stock_quantity` | Current inventory quantity |
| `product_status` | Product availability status |
| `created_at` | Source record creation timestamp |
| `updated_at` | Source record modification timestamp |

#### websites

Stores information about the available e-commerce storefronts.

| Column | Purpose |
|---|---|
| `website_id` | Business identifier |
| `website_name` | Website name |
| `domain` | Website domain |
| `region` | Geographic region |
| `currency` | Website currency |
| `status` | Website status |
| `created_at` | Source record creation timestamp |

#### promotions

Stores promotional campaigns and discount information.

| Column | Purpose |
|---|---|
| `promotion_id` | Business identifier |
| `promotion_name` | Promotion name |
| `coupon_code` | Associated coupon code |
| `discount_type` | Discount calculation type |
| `discount_value` | Discount value |
| `start_date` | Promotion start date |
| `end_date` | Promotion end date |
| `campaign_status` | Campaign status |

#### order_items

Stores individual product lines belonging to customer orders.

| Column | Purpose |
|---|---|
| `order_id` | Order identifier |
| `order_line_id` | Individual order line identifier |
| `customer_id` | Customer business identifier |
| `product_id` | Product business identifier |
| `website_id` | Website business identifier |
| `promotion_id` | Promotion business identifier |
| `order_timestamp` | Order transaction timestamp |
| `quantity` | Quantity purchased |
| `unit_price` | Selling price per unit |
| `discount_value` | Discount value |
| `discount_type` | Discount calculation type |
| `line_total` | Source-calculated line amount |
| `payment_method` | Payment method |
| `payment_status` | Payment status |
| `shipping_status` | Shipping status |
| `shipping_address` | Delivery address |
| `order_status` | Order status |
| `customer_notes` | Additional customer information |
| `created_at` | Source record creation timestamp |
| `updated_at` | Source record modification timestamp |

### 2.3 Source Data Considerations

The source data is intentionally not assumed to be clean.

Potential data-quality issues include:

- Leading and trailing whitespace.
- Inconsistent text casing.
- Invalid email addresses.
- Missing values and null references.
- Duplicate order lines.
- Invalid quantities and prices.
- Incorrect source-calculated line totals.
- Invalid timestamps.
- Inconsistent category and country representations.
- Promotions outside their validity periods.

These conditions are used to demonstrate data validation, transformation and rejected-record handling during ETL.

### 2.4 Source-to-Warehouse Mapping

Not every source attribute is required in the analytical warehouse.

| Source attribute | Transformation | Warehouse destination |
|---|---|---|
| Customer first and last name | Combine and trim | `dim_customer` |
| Email | Trim and lowercase | `dim_customer` |
| City | Trim and standardize | `dim_customer` |
| Country code | Lookup and standardize | `dim_customer` |
| Product name | Trim | `dim_product` |
| Unit cost | Validate | `dim_product` |
| Website domain | Normalize | `dim_website` |
| Coupon code | Validate against promotion | `dim_promotion` |
| Order timestamp | Derive calendar date | `dim_datetime` |
| Order ID and line ID | Preserve | `fact_sales` |
| Quantity and unit price | Validate | `fact_sales` |
| Discount | Calculate | `fact_sales` |
| Line total | Recalculate and compare | `fact_sales` |
| Payment method | Exclude from current analytical scope | None |
| Shipping status | Exclude from current analytical scope | None |
| Customer notes | Exclude | None |
| Stock quantity | Exclude from sales warehouse | None |
| Created/updated timestamps | Use for extraction where needed | None |

Source attributes such as inventory quantity, payment information and shipping details are operational data. They are not included in the current warehouse because they are outside the project's analytical scope.

Source modification timestamps can still be useful for incremental extraction even when they are not loaded into warehouse tables.

---

## 3. Database Architecture

The PostgreSQL database is organized into three schemas.

| Schema | Responsibility |
|---|---|
| `staging` | Holds extracted source records before transformation and warehouse loading |
| `warehouse` | Stores cleaned dimensional and transactional data |
| `marts` | Exposes department-oriented analytical views |

---

## 4. Staging Layer

### 4.1 Purpose

The staging layer temporarily stores records extracted from the source CSV files.

It provides an intermediate area where source records can be loaded before validation, cleaning and transformation.

The staging tables are organized around the five source entities.

### 4.2 Staging Tables

| Staging table | Source file |
|---|---|
| `staging.customers` | `customers.csv` |
| `staging.products` | `products.csv` |
| `staging.websites` | `websites.csv` |
| `staging.promotions` | `promotions.csv` |
| `staging.order_items` | `order_items.csv` |

The staging structures retain the source attributes needed by the ETL process, including fields that may not be included in the final warehouse.

### 4.3 Staging Responsibilities

The staging layer supports:

- Loading extracted CSV records into PostgreSQL.
- Preserving source values before warehouse transformation.
- Providing input for data-quality validation.
- Identifying missing or invalid references.
- Detecting duplicate transactional records.
- Supporting dimension and fact loading.

Staging is treated as a temporary ETL layer rather than a permanent historical data store.

After a successful warehouse load, the staging tables are cleared. If the loading process fails, the staged records are retained for investigation and retry.

---

## 5. Data Warehouse Design

### 5.1 Overview

The warehouse follows a Star Schema.

It contains one central fact table and five dimension tables.

| Table | Type | Description |
|---|---|---|
| `warehouse.fact_sales` | Fact | Stores sales transactions at product-line level |
| `warehouse.dim_customer` | Dimension | Stores customer attributes and historical changes |
| `warehouse.dim_product` | Dimension | Stores product descriptive attributes |
| `warehouse.dim_website` | Dimension | Stores website and storefront attributes |
| `warehouse.dim_promotion` | Dimension | Stores promotional campaign attributes |
| `warehouse.dim_datetime` | Dimension | Stores calendar-date attributes |

### 5.2 Star Schema

![Star Schema](./images/star_schema.png)


The fact table contains foreign keys referencing the dimensions, along with the transactional measures used for analysis.

### 5.3 Fact Table

#### warehouse.fact_sales

Stores sales transactions at the individual order-line level.

**Grain:** One row represents one product line within an order.

The combination of `order_id` and `order_line_id` uniquely identifies a transaction line.

| Column | Description |
|---|---|
| `order_id` | Order identifier; retained as a degenerate dimension |
| `order_line_id` | Individual order line identifier |
| `customer_key` | Customer dimension surrogate key |
| `product_key` | Product dimension surrogate key |
| `website_key` | Website dimension surrogate key |
| `promotion_key` | Promotion dimension surrogate key |
| `date_key` | Calendar date dimension key |
| `quantity` | Number of units purchased |
| `unit_price` | Selling price per unit |
| `gross_amount` | Amount before discount |
| `discount_amount` | Calculated discount amount |
| `net_amount` | Amount after discount |
| `cost_amount` | Total cost of the purchased products |
| `profit_amount` | Net revenue minus cost |

**Key design**

- The fact table uses dimension surrogate keys for dimensional references.
- `(order_id, order_line_id)` is the business-level uniqueness constraint.
- The dimension keys are resolved during fact loading.
- Missing or unresolved dimension references use the unknown surrogate key `-1`.

**Measure calculations**

| Measure | Calculation |
|---|---|
| Gross amount | `quantity × unit_price` |
| Discount amount | Calculated using the applicable discount type and value |
| Net amount | `gross_amount - discount_amount` |
| Cost amount | `quantity × unit_cost` |
| Profit amount | `net_amount - cost_amount` |

Cost and profit may be unavailable when reliable product cost information is missing. Negative profit is valid and should not automatically cause a record to be rejected.

### 5.4 Dimension Tables

#### warehouse.dim_customer

Stores customer descriptive attributes and maintains customer history.

**Business key:** `customer_id`

**Surrogate key:** `customer_key`

**SCD strategy:** Type 2

Customer attributes include:

- Customer name.
- Email address.
- City.
- Country.
- Gender.
- Date of birth.
- Registration date.

SCD Type 2 preserves historical versions of customer records.

When a tracked customer attribute changes:

1. The existing customer version is marked as historical.
2. Its validity period is closed.
3. A new dimension record is inserted with a new surrogate key.
4. The new record is marked as the current version.

The dimension uses historical tracking attributes such as effective dates and a current-record indicator.

This allows historical sales transactions to remain associated with the customer version that was valid when the transaction occurred.

#### warehouse.dim_product

Stores descriptive product information.

**Business key:** `product_id`

**Surrogate key:** `product_key`

**SCD strategy:** Type 1

Product attributes include:

- Product name.
- Category.
- Subcategory.
- Brand.
- Unit cost.
- Selling price.

SCD Type 1 updates existing dimension records when product attributes change.

Historical versions are not maintained for this dimension.

#### warehouse.dim_website

Stores website and storefront information.

**Business key:** `website_id`

**Surrogate key:** `website_key`

**SCD strategy:** Type 1

Website attributes include:

- Website name.
- Domain.
- Region.
- Currency.
- Status.

Changes overwrite the existing dimension attributes.

#### warehouse.dim_promotion

Stores promotional campaign information.

**Business key:** `promotion_id`

**Surrogate key:** `promotion_key`

**SCD strategy:** Type 1

Promotion attributes include:

- Promotion name.
- Coupon code.
- Discount type.
- Discount value.
- Start date.
- End date.
- Campaign status.

Changes overwrite the existing dimension attributes.

#### warehouse.dim_datetime

Stores calendar-date attributes used for time-based reporting.

The initial design considered a timestamp-level dimension. This was later changed to a date-level dimension because the current analytical requirements focus on calendar dates rather than individual hours or minutes.

**Key design**

| Column | Description |
|---|---|
| `datetime_key` | Dimension surrogate primary key |
| `date_key` | Integer date key in `YYYYMMDD` format |
| `date_value` | Actual calendar date |
| `year` | Calendar year |
| `quarter` | Calendar quarter |
| `month` | Numeric month |
| `month_name` | Month name |
| `day` | Day of the month |
| `weekday` | Day of the week |

`date_key` and `date_value` are unique.

The fact table references the dimension using `date_key`. The timestamp from the source transaction is converted to its calendar-date component during fact loading.

---

## 6. Key and Relationship Design

### 6.1 Business Keys and Surrogate Keys

The source system identifies records using business identifiers such as `customer_id`, `product_id` and `website_id`.

The warehouse uses surrogate keys as primary keys for its dimensions.

| Dimension | Business key | Surrogate key |
|---|---|---|
| Customer | `customer_id` | `customer_key` |
| Product | `product_id` | `product_key` |
| Website | `website_id` | `website_key` |
| Promotion | `promotion_id` | `promotion_key` |
| Date | `date_value` | `datetime_key` |

The business keys support matching source records to existing warehouse entities. Surrogate keys provide stable warehouse relationships and support historical dimension versions.

### 6.2 Unknown Dimension Members

The warehouse uses `-1` as the unknown dimension surrogate key.

When a source reference is missing or cannot be resolved, the ETL process assigns the corresponding unknown dimension key instead of leaving the fact foreign key null.

This provides consistent dimension references and allows fact records to be retained when an associated dimension member is unavailable.

The corresponding unknown dimension records must exist before fact loading.

### 6.3 Relationship Summary

| Fact column | Referenced dimension | Dimension key |
|---|---|---|
| `customer_key` | `dim_customer` | `customer_key` |
| `product_key` | `dim_product` | `product_key` |
| `website_key` | `dim_website` | `website_key` |
| `promotion_key` | `dim_promotion` | `promotion_key` |
| `date_key` | `dim_datetime` | `date_key` |

---

## 7. Data Quality and Transformation

The ETL process handles source data-quality issues before records are loaded into the warehouse.

| Data-quality issue | Handling |
|---|---|
| Leading/trailing whitespace | Trim text values |
| Inconsistent casing | Standardize relevant text fields |
| Invalid email | Validate and handle according to validation rules |
| Missing dimension reference | Resolve to unknown key where appropriate |
| Duplicate order line | Prevent duplicate fact loading |
| Invalid quantity | Reject invalid transactional records |
| Invalid unit price | Validate before calculating measures |
| Incorrect line total | Recalculate and compare against source value |
| Invalid timestamp | Reject or handle as invalid input |
| Expired promotion | Validate against promotion validity rules |

Validation and transformation rules determine whether a record can be corrected, retained with an unknown dimension reference, or rejected.

The objective is to preserve valid transactional data without allowing invalid values to corrupt warehouse measures.


---

## 8. Data Marts

The `marts` schema provides department-oriented analytical views over the central warehouse.

The marts do not duplicate the underlying warehouse data. They expose selected attributes and measures through logical views.

| Mart | Purpose |
|---|---|
| Sales Mart | Sales performance, product profitability, website performance and promotion-related sales analysis |
| Marketing Mart | Customer purchasing behaviour, customer segmentation, repeat purchasing and promotion analysis |

### 8.1 Sales Mart

The Sales Mart exposes:

- `sales_performance`
- `product_performance`
- `website_performance`
- `promotion_performance`

It provides transaction-level sales information and aggregated performance measures.

### 8.2 Marketing Mart

The Marketing Mart exposes:

- `customer_analytics`
- `customer_segments`
- `repeat_customer_analysis`
- `promotion_analysis`

Customer analytics group historical SCD Type 2 records using the customer business identifier so that multiple historical versions are treated as one customer.

Promotion analysis counts distinct business customers rather than distinct customer surrogate keys.

Customer contact information is intentionally excluded from the Marketing Mart.

### 8.3 Access Control

Department-specific PostgreSQL roles control access to approved mart views.

- `sales_analyst` receives access to Sales Mart views.
- `marketing_analyst` receives access to Marketing Mart views.

for detailed information : [data_marts.md](data_marts.md)

---

## 9. Design Decisions

| Area | Final design decision |
|---|---|
| Database | PostgreSQL |
| ETL tool | Pentaho Data Integration 9.3 |
| Source format | CSV |
| Database schemas | `staging`, `warehouse`, `marts` |
| Warehouse model | Star Schema |
| Fact table | `fact_sales` |
| Fact grain | One row per product line in an order |
| Fact uniqueness | `(order_id, order_line_id)` |
| Customer history | SCD Type 2 |
| Product history | SCD Type 1 |
| Website history | SCD Type 1 |
| Promotion history | SCD Type 1 |
| Date dimension | Calendar-date level |
| Date key | Integer `YYYYMMDD` |
| Unknown dimension key | `-1` |
| Fact loading | Incremental |
| Duplicate prevention | Order and order-line business identifiers |
| Staging cleanup | Only after successful warehouse loading |
| Departmental access | Sales and Marketing mart views |

---

## 10. Related Project Documentation

| Document                       | Description                                   |
| ------------------------------ | --------------------------------------------- |
| [README.md](../README.md)      | Project overview and setup information        |
| [data_marts.md](data_marts.md) | Mart design, views and access-control details |
