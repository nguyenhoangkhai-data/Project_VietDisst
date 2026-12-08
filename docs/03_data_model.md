# 03 · Data model

The warehouse follows the **Medallion** architecture on PostgreSQL, with a **star schema** (Kimball) in Gold: 6 dimensions, 4 facts, 2 bridges and 3 marts used for reconciliation. Power BI reads Gold through 15 views `dwh.v_*` (project brief: "Serving · views · Power BI reads from the dwh schema").

## 1. Layers

| Layer | Schema | What it does |
| --- | --- | --- |
| **Bronze** | `raw` | Stores every column unchanged as text, appended by batch, with lineage metadata (`_batch_id`, `_source_file`, `_source_sheet`, `_file_checksum`, `_source_modified_at`, `_ingested_at`), and writes `raw.ingest_log`; skips files whose checksum matches the latest successful load |
| **Silver** | `staging` | Selects the latest SUCCESS batch (`staging.v_latest_batch`), turns empty strings into NULL, casts types directly (`::date`, `::numeric`, `::integer`), standardizes values (Yes/No → boolean, NET30 → 30), splits the promotion product list |
| **Gold** | `dwh` | Dims, facts, bridges, marts; surrogate keys; SCD2; Unknown row −1. Also holds the 15 views `v_*` that Power BI reads: only the columns reports need, stable data types, no personal data; they add the shared region table `dim_region`, and `dim_date` keeps only years with data |

The views are built by the last pipeline step (`serving`). They are part of Gold, not a fourth layer: Medallion has only Bronze, Silver and Gold.

## 2. Bus matrix (business process × dimension)

| Fact (process) | Grain | Date | Employee | Customer | Product | Distributor | Promotion | BRD |
| --- | --- | :-: | :-: | :-: | :-: | :-: | :-: | --- |
| `fact_sales` | 1 product in 1 sales order | ✓ | ✓ (SCD2) | ✓ | ✓ |  | flag `is_promo_period` | A-01, A-03, A-04 |
| `fact_returns` | 1 return | ✓ return date | ✓ of the original line | ✓ | ✓ |  |  | A-01 |
| `fact_targets` | employee × month × version | ✓ | ✓ (SCD2) |  |  |  |  | A-01, A-02 |
| `fact_distributor_orders` | 1 product in 1 distributor order | ✓ |  |  | ✓ | ✓ | flag `is_promo_period` | B-01, B-02 |
| `bridge_customer_employee` | customer × assigned employee | validity | ✓ | ✓ |  |  |  | A-03 |
| `bridge_promotion_product` | promotion × product | date range |  |  | ✓ |  | ✓ | A-03, B-04 |
| Distributor targets | — | | | | | | | B-02: missing data |
| Inventory | — | | | | | | | B-03: missing data |

## 3. Relationship diagram

![ERD](images/erd.png)

The diagram is taken from the Model view in Power BI. Compared with Gold (`dwh`), Power BI adds the shared region table `dim_region` (view `dwh.v_dim_region`, 3 regions), which filters both `dim_employees` and `dim_distributors`, so one region slicer filters direct sales and distribution.

The semantic model has 21 relationships, all **single-direction** (dimensions filter facts). The two bridges only receive filters and do not pass them on, so there are no ambiguous filter paths.

## 4. SCD Type 2 for employees

Goal (BRD BR-A-04): when an employee moves to another region, earlier sales stay with the old region.

| employee_key | employee_id | region | team | status | effective_from | effective_to | is_current |
| ---: | --- | --- | --- | --- | --- | --- | --- |
| 19 | EMP1018 | Miền Bắc | Team Bắc 2 | Active | 2024-01-01 | 2024-06-30 | false |
| 20 | EMP1018 | Miền Nam | Team Nam 3 | Active | 2024-07-01 | 9999-12-31 | true |

- History source: sheet v1 (01/01) is compared with v2 (01/07) of SRC07 on `region`, `team`, `status`, `position`, and checked against Change_Log (test `br_employee_changes_match_change_log`). Result: 114 employees + 13 changes = 127 rows.
- The old row closes the day before the effective date in Change_Log (30/06/2024); the new row opens on 01/07/2024. `resign_date` is kept to look up the actual leaving date (May–June).
- Facts join by date: `fact_sales` uses the version valid on `order_date`, `fact_targets` the version on the first day of the month. Test `gold_sales_employee_version_valid` checks this.
- Returns take the `employee_key` of the original sales line (not looked up again by return date), so returns after a transfer are still deducted from the old region.
- `dim_distributors` has the same SCD2 structure, but SRC06 has only one snapshot, so each distributor has 1 row.

## 5. Choosing the plan version

`fact_targets` keeps every version (v1: 1,332 rows, v2: 618 rows) and adds 2 flags:

- `is_effective`: the version the company applies to a month = the version with the latest `version_date` among versions valid on the first day of the month. In 2024: months 1–6 use v1, months 7–12 use v2.
- `is_latest`: the latest version available for that employee and month.

Versions of the same employee and month must not be added together. Adding v3 needs no code change.

| Version | Issued | Validity (from source) | Months applied | Employees | Total target |
| --- | --- | --- | --- | ---: | ---: |
| v1 | 05/01/2024 | 01/01–31/12/2024 | 1–6 | 111 | 280.00 bn (12 months) |
| v2 | 03/07/2024 | 01/07–31/12/2024 | 7–12 | 103 | 140.00 bn (6 months) |

### Viewing data at a point in time (BRD 5.3)

`02_sql_analytics/ELT_dwh/point_in_time.sql` has two functions, created in the `gold` step:

```sql
-- Plan in effect on a date: on 30/06 only v1, on 31/12 v1 for months 1–6 and v2 for months 7–12
SELECT plan_version, SUM(target_revenue) FROM dwh.fn_targets_as_of('2024-06-30') GROUP BY 1;
SELECT plan_version, SUM(target_revenue) FROM dwh.fn_targets_as_of('2024-12-31') GROUP BY 1;

-- Region, team and position of each employee on a date (reads the SCD2 history)
SELECT region, COUNT(*) FROM dwh.fn_employees_as_of('2024-03-01') GROUP BY 1;
```

## 6. Unknown row (−1)

Every dimension referenced by a fact has a row with key = −1, "Không xác định" (unknown). Codes not found in a join get −1 instead of losing the fact row or failing the insert; test `gold_unknown_keys_in_facts` warns when rows fall into −1 (2024 data: 0 rows).

## 7. Power BI semantic model

- Import mode, 125 columns, 15 tables from views `dwh.v_*` and 6 calculated tables: `Top N` (number of customers shown), `Plan Version` (plan versions, generated from data), `Report Date` (simulated reporting date), `SLA Scenario` (promised lead time scenarios), `Period Comparison` (4 periods compared with last year), `_Measures` (184 measures in 9 folders).
- `dim_date` is marked as a date table, with sort columns for month, quarter and week labels.
- 5 RLS roles from BRD section 5.2: Executives, Regional Managers, Team Leads, Sales Staff, Distributor Managers. The hidden table `security_users` maps the sign-in email to region, team and employee ID. The role "Regional Managers" also filters `dim_region`, so the region slicer does not show other regions.
