# 02 · Gold data dictionary (schema `dwh`)

Each table lists its purpose, key, source and columns. Data types come from PostgreSQL. Power BI reads these tables through views `dwh.v_*`; each view takes only the columns reports need, listed in the [last section](#columns-used-by-power-bi).

Conventions: `*_key` is a surrogate key generated when the table is built; `-1` is the "Không xác định" (unknown) row for codes not found in a join. Tables are fully rebuilt on every pipeline run.

Columns in **bold** are new compared with the source data: surrogate keys, derived columns or renamed columns.

## `dwh.dim_customers`

One row per customer (SCD1), with the assigned employee and purchase milestones. Key `customer_key`; sources SRC03, SRC08, SRC01.

| Column | Type | Description |
| --- | --- | --- |
| **`customer_key`** | bigint | Customer surrogate key (-1 = unknown) |
| `customer_id` | text | Customer ID |
| `customer_name` | text | Customer name |
| **`customer_label`** | text | ID · customer name |
| `customer_type` | text | Customer type |
| `channel` | text | Channel |
| `province` | text | Province |
| `region` | text | Region |
| `address` | text | Address |
| `phone` | text | Phone |
| `tax_code` | text | Tax code |
| `join_date` | date | Date the customer joined |
| **`is_new_customer`** | boolean | Joined since the start of the data (new customer definition) |
| `credit_limit` | numeric | Credit limit |
| `status` | text | Status |
| **`assigned_employee_id`** | text | Assigned employee (SRC08) |
| **`assigned_employee_name`** | text | Name of the assigned employee |
| **`first_order_date`** | date | Date of the first non-cancelled order |
| **`order_count`** | integer | Number of non-cancelled orders |
| **`has_orders`** | boolean | Has orders in the data period |

## `dwh.dim_date`

One row per day from 2022 to 2026, with calendar and fiscal years (starting 01/09). Key `date_key`; generated with SQL.

| Column | Type | Description |
| --- | --- | --- |
| **`date_key`** | integer | Date key as YYYYMMDD |
| **`full_date`** | date | Date |
| **`month_start_date`** | date | First day of the month |
| **`week_start_date`** | date | Monday of the week |
| **`calendar_year`** | integer | Calendar year |
| **`calendar_quarter`** | integer | Quarter |
| **`calendar_month`** | integer | Month |
| **`day_of_month`** | integer | Day of month |
| **`day_of_week`** | integer | Day of week (1 = Monday) |
| **`day_name`** | text | Day name (Monday…Sunday) |
| **`week_of_year`** | integer | ISO week |
| **`iso_year`** | integer | ISO year of the week |
| **`is_weekend`** | boolean | Weekend |
| **`year_month_key`** | integer | YYYYMM, used for sorting |
| **`month_label`** | text | Month label Jan 2024 |
| **`month_name`** | text | Month name Jan…Dec |
| **`quarter_label`** | text | Quarter label Q1/2024 |
| **`half_year_label`** | text | Half-year label H1/2024 |
| **`week_label`** | text | Week label |
| **`fiscal_year`** | integer | Fiscal year (named after the starting year) |
| **`fiscal_year_label`** | text | FY2023 |
| **`fiscal_month`** | integer | Fiscal month (September = 1) |
| **`fiscal_quarter`** | integer | Fiscal quarter |
| **`fiscal_quarter_label`** | text | FY2023 Q1 |

## `dwh.dim_distributors`

One row per version of a distributor (SCD2, currently 1 version each), with the managing supervisor. Key `distributor_key`; sources SRC06, SRC07.

| Column | Type | Description |
| --- | --- | --- |
| **`distributor_key`** | bigint | Distributor surrogate key (-1 = unknown) |
| `distributor_id` | text | Distributor ID |
| `distributor_name` | text | Distributor name |
| **`distributor_label`** | text | ID · distributor name |
| `tier` | text | Distributor tier |
| `channel` | text | Channel |
| `province` | text | Province |
| `region` | text | Region |
| `contact_person` | text | Contact person |
| `phone` | text | Phone |
| `email` | text | Email |
| `tax_code` | text | Tax code |
| `join_date` | date | Start of cooperation |
| `credit_limit` | numeric | Credit limit |
| `status` | text | Status |
| `assigned_supervisor_id` | text | Managing Sales Supervisor |
| **`supervisor_name`** | text | Supervisor name |
| **`effective_from`** | date | Start of validity |
| **`effective_to`** | date | End of validity (9999-12-31 = still valid) |
| **`is_current`** | boolean | Current row |

## `dwh.dim_employees`

One row per version of an employee, keeping the history of region, team and status with SCD2. Key `employee_key`; source SRC07 (v1, v2, Change_Log).

| Column | Type | Description |
| --- | --- | --- |
| **`employee_key`** | bigint | Surrogate key of the employee version (-1 = unknown) |
| `employee_id` | text | Employee ID (business key) |
| `full_name` | text | Full name |
| **`employee_label`** | text | ID · full name |
| `gender` | text | Gender |
| `date_of_birth` | date | Date of birth |
| `join_date` | date | Date joined |
| `position` | text | Position |
| **`position_group`** | text | Position group used for filtering: Nhân viên kinh doanh, Giám sát, Quản lý vùng (Sales Rep, Supervisor, Area Manager) |
| `region` | text | Region |
| `team` | text | Team |
| `email` | text | Email (used for RLS) |
| `phone` | text | Phone |
| `status` | text | Status |
| `resign_date` | date | Actual leaving date |
| `transfer_note` | text | Transfer note |
| **`change_type`** | text | Change type of the version: Ban đầu, Chuyển vùng, Nghỉ việc (initial, transfer, resignation) |
| **`effective_from`** | date | Start of validity |
| **`effective_to`** | date | End of validity (9999-12-31 = still valid) |
| **`is_current`** | boolean | Current row |

## `dwh.dim_products`

One row per product (SCD1). Key `product_key`; source SRC04.

| Column | Type | Description |
| --- | --- | --- |
| **`product_key`** | bigint | Product surrogate key (-1 = unknown) |
| `product_id` | text | Product ID |
| `product_name` | text | Product name |
| **`product_label`** | text | ID · product name |
| `category` | text | Category |
| `sub_category` | text | Sub-category |
| `unit` | text | Unit of measure |
| `unit_price` | numeric | List price |
| `cost_price` | numeric | Cost price |
| `weight_gram` | numeric | Weight (g) |
| `status` | text | Status |
| `launch_date` | date | Launch date |

## `dwh.dim_promotions`

One row per promotion. Key `promotion_key`; source SRC10.

| Column | Type | Description |
| --- | --- | --- |
| **`promotion_key`** | bigint | Promotion surrogate key |
| `promotion_id` | text | Promotion ID |
| `promotion_name` | text | Promotion name |
| **`promotion_label`** | text | ID · promotion name |
| `promotion_type` | text | Promotion type |
| `target_channel` | text | Applicable channel (All = every channel) |
| `target_region` | text | Applicable region (All = nationwide) |
| `start_date` | date | Start date |
| `end_date` | date | End date |
| **`duration_days`** | integer | Promotion days |
| `discount_pct` | numeric | Discount % |
| `min_order_quantity` | numeric | Minimum quantity |
| `budget_vnd` | numeric | Budget |
| `actual_cost_vnd` | numeric | Actual cost |
| `status` | text | Status |
| `created_by` | text | Created by |

## `dwh.bridge_customer_employee`

One row per customer assigned to an employee within a validity period. Key `territory_id`; source SRC08.

| Column | Type | Description |
| --- | --- | --- |
| `territory_id` | text | Assignment record ID |
| **`customer_key`** | bigint | Customer surrogate key (-1 = unknown) |
| **`employee_key`** | bigint | Surrogate key of the employee version (-1 = unknown) |
| `customer_id` | text | Customer ID |
| `employee_id` | text | Employee ID (business key) |
| `region` | text | Region |
| `team` | text | Team |
| `effective_date` | date | Effective date |
| `expiry_date` | date | Expiry date |
| `version` | text | Version |

## `dwh.bridge_promotion_product`

One row per promotion × product pair (many-to-many). Key `promotion_key` + `product_key`; source SRC10 (`applicable_products`).

| Column | Type | Description |
| --- | --- | --- |
| **`promotion_key`** | bigint | Promotion surrogate key |
| **`product_key`** | bigint | Product surrogate key (-1 = unknown) |
| `promotion_id` | text | Promotion ID |
| `product_id` | text | Product ID |

## `dwh.fact_distributor_orders`

One row per product in a distributor order. Key `distributor_order_key` (business key: `order_id` + `product_id`); source SRC05.

| Column | Type | Description |
| --- | --- | --- |
| **`distributor_order_key`** | bigint | Surrogate key of the distributor order line |
| `order_id` | text | Order ID |
| `product_id` | text | Product ID |
| `order_date` | date | Order date |
| **`date_key`** | integer | Date key as YYYYMMDD |
| **`distributor_key`** | bigint | Distributor surrogate key (-1 = unknown) |
| **`product_key`** | bigint | Product surrogate key (-1 = unknown) |
| **`order_region`** | text | Region of the order |
| **`order_channel`** | text | Channel of the order |
| `product_category` | text | Category |
| `qty_ordered` | numeric | Quantity ordered |
| `qty_delivered` | numeric | Quantity delivered |
| **`qty_delivered_ontime`** | numeric | Quantity delivered on time (0 if late or cancelled) |
| `unit_price_list` | numeric | List price |
| `distributor_price` | numeric | Price to the distributor |
| **`ordered_amount`** | numeric | Order value |
| `delivered_amount` | numeric | Delivered value |
| `expected_delivery_date` | date | Promised delivery date |
| `actual_delivery_date` | date | Actual delivery date |
| **`promised_days`** | integer | Promised lead time (days) |
| **`lead_time_days`** | integer | Actual lead time (days) |
| `delivery_status` | text | Delivery status |
| **`is_cancelled`** | boolean | Cancelled line |
| **`is_ontime`** | boolean | Delivered on time (NULL for cancelled lines) |
| `payment_terms` | text | Payment terms |
| **`payment_terms_days`** | integer | Payment days (COD = 0) |
| **`is_promo_period`** | boolean | Sold during a promotion for the same product, channel and region |

## `dwh.fact_returns`

One row per return, linked to the original sales line and recorded by return date. Key `return_key` (business key: `return_id`); sources SRC09 and `fact_sales`.

| Column | Type | Description |
| --- | --- | --- |
| **`return_key`** | bigint | Return surrogate key |
| `return_id` | text | Return ID |
| `original_order_id` | text | Original sales order ID |
| `product_id` | text | Product ID |
| **`original_sales_key`** | bigint | Key of the original line in fact_sales |
| `return_date` | date | Return date (recording period) |
| **`date_key`** | integer | Date key as YYYYMMDD |
| **`employee_key`** | bigint | Surrogate key of the employee version (-1 = unknown) |
| **`customer_key`** | bigint | Customer surrogate key (-1 = unknown) |
| **`product_key`** | bigint | Product surrogate key (-1 = unknown) |
| **`return_region`** | text | Region on the return |
| **`return_province`** | text | Province on the return |
| `return_quantity` | numeric | Returned quantity |
| `unit_price` | numeric | List price |
| `return_amount` | numeric | Return value from source (price before discount) |
| `return_reason` | text | Return reason |
| `status` | text | Status |
| **`is_processed`** | boolean | Return in status "Đã xử lý" (processed; deducted from net revenue) |

## `dwh.fact_sales`

One row per product in a direct sales order. Key `sales_key` (business key: `order_id` + `product_id`); source SRC01.

| Column | Type | Description |
| --- | --- | --- |
| **`sales_key`** | bigint | Sales line surrogate key |
| `order_id` | text | Order ID |
| `product_id` | text | Product ID |
| `order_date` | date | Order date |
| **`date_key`** | integer | Date key as YYYYMMDD |
| **`employee_key`** | bigint | Surrogate key of the employee version (-1 = unknown) |
| **`customer_key`** | bigint | Customer surrogate key (-1 = unknown) |
| **`product_key`** | bigint | Product surrogate key (-1 = unknown) |
| **`sales_region`** | text | Region of the order |
| **`sales_province`** | text | Province of the order |
| **`sales_channel`** | text | Channel of the order |
| `quantity` | numeric | Quantity |
| `unit_price` | numeric | List price |
| `discount_pct` | numeric | Discount % |
| `discount_amount` | numeric | Discount amount |
| `gross_amount` | numeric | Amount before discount |
| `net_amount` | numeric | Amount after discount (revenue of the line) |
| **`cost_amount`** | numeric | Quantity × cost price |
| `delivery_status` | text | Delivery status |
| **`is_delivered`** | boolean | Delivered line (counts as revenue) |
| **`is_cancelled`** | boolean | Cancelled line |
| `payment_method` | text | Payment method |
| `payment_status` | text | Payment status |
| **`is_promo_period`** | boolean | Sold during a promotion for the same product, channel and region |

## `dwh.fact_targets`

One row per target of an employee × month × version, with version flags. Key `target_key` (business key: `employee_id` + `year` + `month` + `plan_version`); source SRC02.

| Column | Type | Description |
| --- | --- | --- |
| **`target_key`** | bigint | Target row surrogate key |
| `employee_id` | text | Employee ID (business key) |
| `year` | integer | Year |
| `month` | integer | Month |
| `plan_version` | text | Plan version |
| **`version_number`** | integer | Version number |
| **`month_start_date`** | date | First day of the month |
| **`date_key`** | integer | Date key as YYYYMMDD |
| **`employee_key`** | bigint | Surrogate key of the employee version (-1 = unknown) |
| `version_date` | date | Issue date of the version |
| `effective_from` | date | Start of validity |
| `effective_to` | date | End of validity of the version |
| **`plan_region`** | text | Region in the plan |
| **`plan_team`** | text | Team in the plan |
| `target_revenue` | numeric | Revenue target |
| `target_quantity` | numeric | Quantity target |
| `target_new_customers` | numeric | New customer target |
| **`is_latest`** | boolean | Latest version of the employee × month (BRD IsLatest) |
| **`is_effective`** | boolean | Version the company applies to that month |

## `dwh.mart_distributor_performance`

One row per distributor and month with its performance. Key `distributor_key` + `month_start_date`; source `fact_distributor_orders`.

| Column | Type | Description |
| --- | --- | --- |
| **`distributor_key`** | bigint | Distributor surrogate key (-1 = unknown) |
| `distributor_id` | text | Distributor ID |
| `distributor_name` | text | Distributor name |
| `tier` | text | Distributor tier |
| `channel` | text | Channel |
| `region` | text | Region |
| `assigned_supervisor_id` | text | Managing Sales Supervisor |
| **`month_start_date`** | date | First day of the month |
| **`total_orders`** | bigint | Orders |
| **`total_lines`** | bigint | Lines |
| **`cancelled_lines`** | bigint | Cancelled lines |
| **`valid_lines`** | bigint | Non-cancelled lines |
| **`ontime_lines`** | bigint | On-time lines |
| `qty_ordered` | numeric | Quantity ordered |
| `qty_delivered` | numeric | Quantity delivered |
| **`qty_delivered_ontime`** | numeric | Quantity delivered on time (0 if late or cancelled) |
| **`ordered_amount_all`** | numeric | Order value including cancelled lines |
| **`ordered_amount`** | numeric | Order value |
| `delivered_amount` | numeric | Delivered value |
| **`avg_lead_time_days`** | numeric | Average lead time |
| **`first_order_date`** | date | First order date in the month (including cancelled orders) |
| **`last_order_date`** | date | Last order date in the month (including cancelled orders) |
| **`max_gap_days`** | integer | Longest gap between two orders (ending in the month) |
| **`had_gap_over_30_days`** | boolean | Stopped ordering for over 30 days |
| **`fill_rate_qty_pct`** | numeric | Quantity fill rate (%) |
| **`ontime_line_pct`** | numeric | % on-time lines |
| **`ontime_fill_rate_pct`** | numeric | On-time fill rate (%) |

## `dwh.mart_promotion_effect`

One row per promotion and channel with sales during and before the promotion. Key `promotion_key` + `channel_group`; sources `fact_sales`, `fact_distributor_orders`, `bridge_promotion_product`.

| Column | Type | Description |
| --- | --- | --- |
| **`promotion_key`** | bigint | Promotion surrogate key |
| `promotion_id` | text | Promotion ID |
| **`channel_group`** | text | Bán trực tiếp / Phân phối (direct sales / distribution) |
| `start_date` | date | Start date |
| `end_date` | date | End date |
| **`duration_days`** | integer | Promotion days |
| **`pre_start`** | date | First day of the prior period |
| **`pre_end`** | date | Last day of the prior period |
| **`days_before_observed`** | integer | Prior days with data |
| **`is_comparable`** | boolean | Enough prior data to calculate uplift |
| **`revenue_during`** | numeric | Sales during the promotion |
| **`revenue_before`** | numeric | Sales before the promotion |
| **`avg_daily_during`** | numeric | Average daily sales during |
| **`avg_daily_before`** | numeric | Average daily sales before |
| **`uplift_pct`** | numeric | Uplift (%) |
| **`incremental_revenue`** | numeric | Estimated incremental sales |

## `dwh.mart_sales_vs_target`

One row per employee and month with actual vs target (used for reconciliation). Key `employee_id` + `month_start_date`; sources `fact_sales`, `fact_returns`, `fact_targets`.

| Column | Type | Description |
| --- | --- | --- |
| `employee_id` | text | Employee ID (business key) |
| **`month_start_date`** | date | First day of the month |
| **`employee_key`** | bigint | Surrogate key of the employee version (-1 = unknown) |
| `full_name` | text | Full name |
| `position` | text | Position |
| `region` | text | Region |
| `team` | text | Team |
| **`company_version`** | text | Company version in effect in the month |
| **`applied_version`** | text | Version in effect for the employee |
| **`has_target`** | boolean | Has a target in the month |
| **`delivered_revenue`** | numeric | Delivered revenue |
| **`processed_returns`** | numeric | Processed returns (by return month) |
| **`pending_returns`** | numeric | Returns in process |
| **`net_revenue`** | numeric | Net revenue |
| **`delivered_quantity`** | numeric | Quantity delivered |
| **`delivered_orders`** | bigint | Delivered orders |
| **`active_customers`** | bigint | Active customers |
| `target_revenue` | numeric | Revenue target |
| `target_quantity` | numeric | Quantity target |
| **`target_revenue_initial`** | numeric | Target of the initial plan (version with the lowest `version_number`, currently v1); the version name is not hard-coded |
| **`revenue_gap`** | numeric | Net revenue − target |
| **`achievement_pct`** | numeric | % achievement |

## Columns used by Power BI

Each view `dwh.v_*` matches one table in the semantic model. Columns not used by relationships, measures, access control or visuals stay in Gold but are not passed to Power BI.

| View | Column |
| --- | --- |
| `v_dim_date` | `date_key`, `date`, `month_start_date`, `week_start_date`, `calendar_month`, `year_month_key`, `month_label`, `month_name`, `week_label`, `fiscal_quarter_key`, `fiscal_quarter_label` |
| `v_dim_employees` | `employee_key`, `employee_id`, `employee_label`, `position`, `position_group`, `region`, `team`, `email`, `change_type`, `effective_from`, `effective_to` |
| `v_dim_customers` | `customer_key`, `customer_label`, `customer_type`, `is_new_customer`, `assigned_employee_name`, `first_order_date` |
| `v_dim_products` | `product_key`, `product_id`, `product_label`, `category`, `sub_category`, `status` |
| `v_dim_distributors` | `distributor_key`, `distributor_label`, `tier`, `channel`, `region`, `status`, `assigned_supervisor_id`, `supervisor_name` |
| `v_dim_region` | `region`, `region_sort` |
| `v_dim_promotions` | `promotion_key`, `promotion_id`, `promotion_label`, `promotion_type`, `start_date_key`, `start_date`, `end_date`, `budget_vnd`, `actual_cost_vnd` |
| `v_bridge_promotion_product` | `promotion_key`, `product_key` |
| `v_bridge_customer_employee` | `customer_key`, `employee_key` |
| `v_fact_sales` | `order_id`, `date_key`, `order_date`, `employee_key`, `customer_key`, `product_key`, `quantity`, `net_amount`, `is_delivered`, `is_cancelled`, `is_promo_period` |
| `v_fact_returns` | `date_key`, `employee_key`, `customer_key`, `product_key`, `return_quantity`, `return_amount`, `status`, `is_processed` |
| `v_fact_targets` | `employee_key`, `date_key`, `month_start_date`, `employee_id`, `plan_version`, `version_number`, `version_date`, `effective_from`, `effective_to`, `target_revenue`, `is_effective` |
| `v_fact_distributor_orders` | `order_id`, `date_key`, `order_date`, `distributor_key`, `product_key`, `qty_ordered`, `qty_delivered`, `qty_delivered_ontime`, `ordered_amount`, `delivered_amount`, `promised_days`, `lead_time_days`, `delivery_status`, `is_cancelled`, `is_ontime`, `is_promo_period` |
| `v_promotion_effect` | `promotion_key`, `channel_group`, `is_comparable`, `revenue_during`, `revenue_before`, `avg_daily_during`, `avg_daily_before`, `uplift_pct`, `incremental_revenue` |
| `v_security_users` | `email`, `employee_id`, `region`, `team` |
