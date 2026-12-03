# 05 · Source data issues

Results of checking the 10 source files for 2024, and how issues are handled in later layers.

## Overview

| Source | Rows | Business key | Empty keys | Duplicate keys | Columns with empty cells |
| --- | ---: | --- | ---: | ---: | --- |
| SRC01 Sales transactions | 119,101 | `order_id` + `product_id` | 0% | 0 | — |
| SRC02 Targets (v1 + v2) | 1,332 + 618 | `employee_id` + `year` + `month` + `plan_version` | 0% | 0 | — |
| SRC03 Customers | 2,000 | `customer_id` | 0% | 0 | `tax_code` 51.8% |
| SRC04 Products | 100 | `product_id` | 0% | 0 | — |
| SRC05 Distributor orders | 35,945 | `order_id` + `product_id` | 0% | 0 | — |
| SRC06 Distributors | 138 | `distributor_id` | 0% | 0 | — |
| SRC07 Employees (v1 + v2) | 114 + 114 | `employee_id` + `version` | 0% | 0 | `resign_date`, `transfer_note` |
| SRC07 Change_Log | 13 | `employee_id` + `effective_date` | 0% | 0 | `new_region`, `new_team` (8 resignation rows) |
| SRC08 Customer assignment | 1,843 | `territory_id` | 0% | 0 | — |
| SRC09 Returns | 3,665 | `return_id` | 0% | 0 | — |
| SRC10 Promotions | 40 | `promotion_id` | 0% | 0 | — |

All empty cells are valid from a business point of view and become NULL in Silver.

## Issues and handling

| # | Issue | Rows | Handling |
| --- | --- | ---: | --- |
| 1 | Cancelled distributor orders still have delivered quantity | 1,740 | Excluded from the fill rate |
| 2 | Flag `ontime_delivery` conflicts with the actual delivery date | 168 | Delivery date is compared directly with the promised date |
| 3 | Returns concentrated on 31/12/2024 | 230 | Kept; note when reading December figures |
| 4 | Resigned employees still have orders after `resign_date` | 547 | Sales kept, using the 01/07 effective date in Change_Log |
| 5 | Orders before the customer's join date | 638 | Orders kept; new customers are based on `join_date` |
| 6 | Seller is not the assigned employee | 4,192 | Revenue goes to the seller on the order |
| 7 | Distributors managed by a supervisor from another region | 89 | Access follows the supervisor, not the region |
| 8 | Promotions without enough prior data | 2 promotions | Uplift not calculated |
| 9 | `Planned` promotions that already have costs | 3 promotions | Kept in the analysis |
| 10 | Data applies v2 until 31/12, the BRD until 30/09 with an additional v3 | — | Data is followed, waiting for confirmation |

Issues 1–8 are monitored by tests in `02_sql_analytics/tests/`. The reasons for each choice are in [06_assumptions_log](06_assumptions_log.md).
