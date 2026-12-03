# 01 · Source data description (SRC01–SRC10)

10 data sources for 2024 of a fast-moving consumer goods distributor operating in 3 regions. Data types are those of the Silver layer; in Bronze every column is text.

## SRC01 · Direct sales transactions (`SRC01_sales_transactions.csv`)

| Column | Type | Description |
| --- | --- | --- |
| `order_id` | text | Sales order ID; one order has several product lines |
| `order_date` | date | Order date |
| `order_month` | integer | Month of the order date |
| `order_quarter` | integer | Quarter of the order date |
| `order_year` | integer | Year of the order date |
| `customer_id` | text | Customer ID (SRC03) |
| `region` | text | Region of the order: Miền Bắc, Miền Trung, Miền Nam (North, Central, South) |
| `province` | text | Province of the order |
| `channel` | text | Sales channel: Traditional Trade, Modern Trade, E-commerce |
| `employee_id` | text | Seller's employee ID (SRC07) |
| `product_id` | text | Product ID (SRC04) |
| `product_category` | text | Product category |
| `quantity` | numeric | Quantity |
| `unit_price` | numeric | List price |
| `discount_pct` | numeric | Discount percentage |
| `discount_amount` | numeric | Discount amount |
| `gross_amount` | numeric | Amount before discount = quantity × unit price |
| `net_amount` | numeric | Amount after discount, the revenue of the line |
| `delivery_status` | text | Delivery status: Delivered, Delivering, Cancelled; only Delivered counts as revenue |
| `payment_method` | text | Payment method: Công nợ, Chuyển khoản, Tiền mặt (credit, transfer, cash) |
| `payment_status` | text | Payment status: Paid, Partial, Unpaid |

## SRC02 · Versioned target plan (`SRC02_sales_target_plan.xlsx`)

| Column | Type | Description |
| --- | --- | --- |
| `plan_version` | text | Plan version: v1, v2 |
| `version_date` | date | Issue date of the version |
| `effective_from` | date | Start of validity |
| `effective_to` | date | End of validity |
| `employee_id` | text | ID of the employee with the target (SRC07) |
| `employee_name` | text | Employee name |
| `region` | text | Employee's region when the plan was made |
| `team` | text | Employee's team when the plan was made |
| `year` | integer | Target year |
| `month` | integer | Target month |
| `target_revenue` | numeric | Revenue target (VND) |
| `target_quantity` | numeric | Quantity target |
| `target_new_customers` | numeric | New customer target |

## SRC03 · Customer master (`SRC03_customer_master.csv`)

| Column | Type | Description |
| --- | --- | --- |
| `customer_id` | text | Customer ID |
| `customer_name` | text | Customer name |
| `customer_type` | text | Customer type: Canteen, Online Seller, Tạp hóa, Cửa hàng tiện lợi, Siêu thị, Nhà hàng (grocery, convenience store, supermarket, restaurant) |
| `channel` | text | Customer channel |
| `province` | text | Province |
| `region` | text | Region |
| `address` | text | Address |
| `phone` | text | Phone |
| `tax_code` | text | Tax code |
| `join_date` | date | Date the customer joined |
| `credit_limit` | numeric | Credit limit |
| `status` | text | Status: Active, Inactive |

## SRC04 · Product master (`SRC04_product_master.xlsx`)

| Column | Type | Description |
| --- | --- | --- |
| `product_id` | text | Product ID |
| `product_name` | text | Product name |
| `category` | text | Category |
| `sub_category` | text | Sub-category |
| `unit` | text | Unit of measure |
| `unit_price` | numeric | List price |
| `cost_price` | numeric | Cost price |
| `weight_gram` | numeric | Weight (grams) |
| `status` | text | Status: Active, Discontinued |
| `launch_date` | date | Launch date |

## SRC05 · Distributor orders (`SRC05_distributor_orders.xlsx`)

| Column | Type | Description |
| --- | --- | --- |
| `order_id` | text | Distributor order ID; one order has several product lines |
| `order_date` | date | Order date |
| `order_month` | integer | Month of the order date |
| `order_quarter` | integer | Quarter of the order date |
| `distributor_id` | text | Distributor ID (SRC06) |
| `region` | text | Distributor region |
| `channel` | text | Distributor channel |
| `product_id` | text | Product ID (SRC04) |
| `product_category` | text | Product category |
| `qty_ordered` | numeric | Quantity ordered |
| `qty_delivered` | numeric | Quantity delivered |
| `fill_rate_pct` | numeric | Delivered vs ordered percentage of the line |
| `unit_price_list` | numeric | List price |
| `distributor_price` | numeric | Price to the distributor |
| `gross_amount` | numeric | Order value = quantity ordered × price to the distributor |
| `delivered_amount` | numeric | Delivered value = quantity delivered × price to the distributor |
| `expected_delivery_date` | date | Promised delivery date |
| `actual_delivery_date` | date | Actual delivery date |
| `ontime_delivery` | boolean | Source on-time flag (Yes/No) |
| `delivery_status` | text | Status: Delivered, Partial, Cancelled |
| `payment_terms` | text | Payment terms: COD, NET15, NET30, NET45 |

## SRC06 · Distributor master (`SRC06_distributor_master.csv`)

| Column | Type | Description |
| --- | --- | --- |
| `distributor_id` | text | Distributor ID |
| `distributor_name` | text | Distributor name |
| `tier` | text | Tier: Nhà phân phối cấp 1, Đại lý cấp 2, Điểm bán lẻ (tier-1 distributor, tier-2 agent, retail point) |
| `channel` | text | Channel |
| `province` | text | Province |
| `region` | text | Region |
| `contact_person` | text | Contact person |
| `phone` | text | Phone |
| `email` | text | Email |
| `tax_code` | text | Tax code |
| `join_date` | date | Start of cooperation |
| `credit_limit` | numeric | Credit limit |
| `status` | text | Status: Active, Inactive |
| `assigned_supervisor_id` | text | ID of the Sales Supervisor managing the distributor (SRC07) |

## SRC07 · Employees (`SRC07_employee_master.xlsx`)

Sheets `Employee_v1_StartYear` (start of year) and `Employee_v2_Adjustment` (adjusted from 01/07) have the same structure:

| Column | Type | Description |
| --- | --- | --- |
| `employee_id` | text | Employee ID |
| `full_name` | text | Full name |
| `gender` | text | Gender |
| `date_of_birth` | date | Date of birth |
| `join_date` | date | Date joined |
| `position` | text | Position: Sales Representative, Senior Sales Representative, Sales Supervisor, Area Manager |
| `region` | text | Region |
| `team` | text | Team |
| `email` | text | Email |
| `phone` | text | Phone |
| `status` | text | Status: Active, Resigned |
| `version` | text | List version: v1, v2 |
| `effective_date` | date | Effective date of the version |
| `resign_date` | date | Actual leaving date |
| `transfer_note` | text | Transfer note |

Sheet `Change_Log`:

| Column | Type | Description |
| --- | --- | --- |
| `employee_id` | text | Employee ID |
| `employee_name` | text | Full name |
| `change_type` | text | Change type: Nghỉ việc, Chuyển vùng (resignation, transfer) |
| `effective_date` | date | Date the change takes effect |
| `old_region` | text | Old region |
| `new_region` | text | New region (empty for resignations) |
| `old_team` | text | Old team |
| `new_team` | text | New team (empty for resignations) |

## SRC08 · Customer assignment (`SRC08_territory_mapping.xlsx`)

| Column | Type | Description |
| --- | --- | --- |
| `territory_id` | text | Assignment record ID |
| `employee_id` | text | Assigned employee ID (SRC07) |
| `customer_id` | text | Assigned customer ID (SRC03) |
| `region` | text | Region |
| `team` | text | Team |
| `effective_date` | date | Start of assignment |
| `expiry_date` | date | End of assignment |
| `version` | text | Assignment version |

## SRC09 · Returns (`SRC09_return_transactions.csv`)

| Column | Type | Description |
| --- | --- | --- |
| `return_id` | text | Return ID |
| `original_order_id` | text | Original sales order ID (SRC01, joined with `product_id`) |
| `return_date` | date | Return date |
| `return_month` | integer | Return month |
| `customer_id` | text | Customer ID |
| `employee_id` | text | Employee ID of the original order |
| `product_id` | text | Returned product ID |
| `region` | text | Region |
| `province` | text | Province |
| `return_quantity` | numeric | Returned quantity |
| `unit_price` | numeric | Unit price before discount of the original line |
| `return_amount` | numeric | Return value = returned quantity × unit price |
| `return_reason` | text | Return reason |
| `status` | text | Status: Đã xử lý, Đang xử lý, Từ chối (processed, in process, rejected) |

## SRC10 · Promotions (`SRC10_promotion_program.xlsx`)

| Column | Type | Description |
| --- | --- | --- |
| `promotion_id` | text | Promotion ID |
| `promotion_name` | text | Promotion name |
| `promotion_type` | text | Promotion type |
| `target_channel` | text | Applicable channel; `All` means every channel |
| `target_region` | text | Applicable region; `All` means nationwide |
| `start_date` | date | Start date |
| `end_date` | date | End date |
| `applicable_products` | text | List of applicable product IDs, separated by `\|` |
| `discount_pct` | numeric | Discount percentage |
| `min_order_quantity` | numeric | Minimum order quantity |
| `budget_vnd` | numeric | Budget (VND) |
| `actual_cost_vnd` | numeric | Actual cost (VND) |
| `status` | text | Status: Completed, Active, Planned |
| `created_by` | text | Created by |
