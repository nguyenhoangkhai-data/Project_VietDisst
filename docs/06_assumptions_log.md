# 06 · Assumptions log

The project uses **16 assumptions**. 6 of them wait for business confirmation because the BRD leaves them open (open questions OQ-01 to OQ-10) or because the BRD differs from the data. A-02 is confirmed by the clarification note in the BRD (section 3.1). Each assumption states the reason and the affected measures.

## Summary

| ID | Assumption | Related to | Confirmed by | Status |
| --- | --- | --- | --- | --- |
| A-01 | The VND 280 bn target belongs to the **direct sales channel** (SRC01) | OQ-06 | Executive Board | Applied, waiting for business |
| A-02 | The fiscal year runs from 01/09 to 31/08; both calendar and fiscal years are used | OQ-01, BRD 3.1 | CFO / Chief Accountant | Confirmed (BRD 3.1) |
| A-03 | v1 applies to months 1–6, v2 to months 7–12 | — | Branch A Owner | Applied, waiting for business |
| A-04 | Revenue counts **Delivered** lines only | BRD 3.1 | Branch A Owner | Applied, waiting for business |
| A-05 | Returns: only "Đã xử lý" (processed) returns are deducted, by return date, attributed to the original seller | — | — | Applied |
| A-06 | New, returning and churned customers (90 days) | OQ-03 | Branch A Owner | Applied, waiting for business |
| A-07 | On-time fill rate by quantity, excluding cancelled lines | OQ-07 | Branch B Owner | Applied |
| A-08 | Employee changes take effect on 01/07/2024; the old row closes on 30/06/2024 | — | — | Applied |
| A-09 | Supervisors stay in the total target but can be viewed separately | — | Branch A Owner | Applied |
| A-10 | Revenue goes to the actual seller, not the assigned employee | — | — | Applied |
| A-11 | Codes not found in master data → Unknown row (key −1) | — | — | Applied |
| A-13 | Distributor targets, distributor history and inventory: missing data; YoY is built and waits for prior-year data; no made-up data | OQ-04/05/06/09 | — | Applied |
| A-14 | Monthly targets; period-end forecast by calendar days; 95% is the level at which a forecast counts as on track | OQ-08, BRD 3.1 | Branch A + B Owner | Applied, waiting for business |
| A-15 | Promotion cost comes from SRC10; all 40 promotions are kept | OQ-10 | Marketing / Accounting | Applied, waiting for business |
| A-16 | Data covers 2024; the "reporting date" is 31/12/2024 by default | — | — | Applied |
| A-17 | Customers with orders before `join_date` keep their orders; the "new customer" month follows the first order | — | — | Applied |

## Details

### A-01 · The 280 bn target is for direct sales

- **Assumption:** the target in SRC02 (VND 280.00 bn for the year, by version in effect) is compared with direct sales revenue from SRC01 only. Distributor orders (SRC05) are not added.
- **Reason:** targets are set per employee, and distributor orders have no employee ID. If both channels were added, the 102 sales reps would not change, and only the 9 supervisors (who manage distributors) would jump to 359–833%. The BRD (OQ-06) mentions a separate distributor target file, so distributor targets are not in SRC02.
- **Affects:** `Net Revenue`, `Target`, `% Achievement`, `Shortfall`.

### A-02 · Fiscal year starts on 01/09 (confirmed)

- **Content:** both year types are used. Calendar year 01/01–31/12; fiscal year 01/09 → 31/08 of the next year, named after the starting year: FY2023 is 01/09/2023–31/08/2024.
- **Basis:** the clarification note in BRD section 3.1 answers OQ-01: both year types are needed, and the fiscal year runs from 01/09 of the previous year to 31/08 of the next.
- **On the dashboard:** slicers *Period (calendar)* and *Period (fiscal)* on pages 00, A01, A02, A03, A04, B01, B02, B03; the period comparison table has a fiscal year-to-date row.
- **Affects:** `Period Revenue`, `Prior-Year Revenue` (fiscal year-to-date row).

### A-03 · Plan version in effect each month

- **Assumption:** each month uses the latest version valid in that month, company-wide: v1 for months 1–6, v2 for months 7–12.
- **Reason:** the data states that v2 is valid 01/07–31/12/2024 and there is no v3. The BRD states that v2 is valid 01/07–30/09. The project follows the data.
- **Affects:** `Target`, `Current Target`, `Version in Effect`.

### A-04 · Revenue counts delivered orders only

- **Assumption:** actual revenue is `net_amount` of Delivered lines. Delivering and Cancelled lines do not count.
- **Reason:** the BRD defines actual revenue as revenue from successfully delivered orders.
- **Affects:** `Delivered Revenue`, `Net Revenue`, `Quantity Sold`.

### A-05 · Returns

- **Assumption:** only "Đã xử lý" (processed) returns are deducted (VND 1.077 bn, 0.77% of delivered revenue), in the month of the **return date**, reducing the revenue of the employee, customer and product of the original sales line.
- **Example:** return RET000001, returned on 13/03/2024 for order ORD0044684 placed on 19/02/2024, is worth VND 480,000. It reduces the **March** revenue of employee EMP1039 (Central region), product PRD0081. February revenue stays unchanged.
- **Reason:** returns in status "Đang xử lý" (in process) may still be rejected, so they are not deducted but shown as "Pending Returns" (VND 0.178 bn). "Từ chối" (rejected) means the company does not take the goods back and revenue stays. Using the return date keeps closed months unchanged, as "in the period" in the BRD requires.
- **Data note:** `return_amount` uses the price before discount, VND 33 million higher than the discounted price. 230 returns are concentrated on 31/12. The project keeps the source figures in both cases.
- **Affects:** `Processed Returns`, `Pending Returns`, `Net Revenue`.

### A-06 · New, returning and churned customers

- **Assumption:**
  - **New customer:** joined from 01/01/2024 (`join_date` in SRC03) and placed the first non-cancelled order in the selected period. 2024 has 67 new customers out of 82 who joined.
  - **Returning customer:** active in the period but not new.
  - **Churned customer:** bought before but has no non-cancelled order in the 90 days up to the reporting date. There are 302 at 31/12/2024.
- **Reason:** data starts on 01/01/2024. If the first order in the data counted as "new", 1,179 customers would be new in January only because 2023 history is missing. Each customer places 27.4 orders a year on average, so 90 days without a purchase is a clear sign.
- **Affects:** `New Customers`, `Returning Customers`, `Churned Customers (90 days)`.

### A-07 · Distribution fill rate

- **Assumption:** the main KPI is **on-time fill rate** = quantity of lines delivered on time ÷ quantity ordered (34.4%). Two supporting metrics: quantity fill rate (84.8%) and % of on-time lines (40.6%).
  - "On time" means actual delivery date ≤ promised date, compared directly from the two date columns, not from the source flag `ontime_delivery` (168 lines conflict).
  - Cancelled lines are excluded from numerator and denominator because the source still records delivered quantity for them.
- **Reason:** no line is delivered at 100% of its quantity. Requiring "on time and in full" per line, as worded in the BRD, gives 0%. Calculating by quantity keeps both ideas: late deliveries do not count, and short deliveries lower the ratio.
- **Affects:** `On-Time Fill Rate`, `Quantity Fill Rate`, `% On-Time Lines`.

### A-08 · Effective date of employee changes

- **Assumption:** the 13 changes in Change_Log (8 resignations, 5 transfers) take effect on 01/07/2024. The old SCD2 row closes on 30/06/2024 and the new one opens on 01/07/2024. Sales before the change stay with the old region and team.
- **Reason:** Change_Log is the clearest source of effective dates and matches employee list v2 and plan v2. `resign_date` is kept in the dimension for lookup.
- **Note:** the 8 resigned employees have 547 sales lines after `resign_date` (May–June) but before the 01/07 effective date. The project keeps these sales.
- **Affects:** measures viewed by region or team, for example `Net Revenue`, `% Achievement`.

### A-09 · Supervisors

- **Assumption:** 9 Sales Supervisors (1 per team) have a target of VND 24.16 bn but sell only VND 0.48 bn directly. The project keeps them in the total target and total shortfall because SRC02 sets targets for them. Page A04 covers sales reps only (Rep and Senior); on other pages, filter the `position` column in the Filters pane to exclude supervisors.
- **Reason:** a supervisor mainly manages distributors. Removing them would make % achievement look better than it is. Whether they should carry direct sales targets is a business decision.
- **Access control:** 89 of 138 distributors (64.5%) are managed by a supervisor from another region, so the role "Distributor Managers" filters by `assigned_supervisor_id`, not by region.
- **Affects:** `Net Revenue (sales reps)`, `Target (sales reps)`, `% Achievement (sales reps)`.

### A-10 · Actual seller

- **Assumption:** revenue always goes to the `employee_id` on the order. The number of assigned customers comes from the SRC08 assignment table (`bridge_customer_employee`).
- **Note:** 4,192 lines (3.5%) were sold by an employee not assigned to the customer. The comparison of revenue by assigned customers on page A04 is therefore approximate.
- **Affects:** `Assigned Customers`, `Customers per Employee`, `Target by Customer Count`.

### A-11 · Unknown row

- **Assumption:** each dimension has an Unknown row with key −1. Fact rows with codes not found in master data join to this row instead of being lost.
- **Check:** test `gold_unknown_member_present` requires a −1 row in every dimension; test `gold_unknown_keys_in_facts` warns when fact rows fall into Unknown. The latest run has none.
- **Affects:** every measure; codes missing from master data are counted under "Không xác định" (unknown) instead of being lost.

### A-13 · BRD requirements without data

| Requirement | What is missing | What the project does |
| --- | --- | --- |
| Year-over-year comparison (BR-A-01, BR-B-01) | 2023 data | Period comparison table (month, quarter, calendar and fiscal year to date) built on A01 and B01; the prior-year column shows "No data" |
| Distributor targets (BR-B-02, OQ-06) | Distributor target file | Distributors are assessed by trend: % change vs prior month, second half vs first half, days since last order |
| History of distributor region and tier changes (BR-B-02) | Several distributor lists over time | `dim_distributors` has SCD2 validity columns; SRC06 has one snapshot, so each distributor has one row |
| Inventory, order forecast, slow-moving stock (BR-B-03, OQ-04, OQ-05, OQ-09) | Inventory data, reorder points | Page B03 states that there is no inventory data |

No made-up data is created for these requirements.
- **Affects:** `Prior-Year Revenue`, `YoY Growth`, `Prior-Month Delivered Value`.

### A-14 · Monthly targets and forecasting

- **Assumption:** targets are set by month (as in SRC02). Month-end and quarter-end forecast = net revenue from the start of the period to the reporting date ÷ days elapsed × days in the period, by **calendar days**.
- **95% threshold:** the BRD states "Confident threshold: 95%" next to linear extrapolation. The project reads it as: a forecast of 95% of target or more is "on track", below 95% is "at risk". The dashboard shows the forecast % without coloring by this threshold. Linear extrapolation gives no statistical confidence interval, so it is not read as a 95% confidence interval.
- **Affects:** `Month-End Forecast`, `Quarter-End Forecast`, `% Forecast Achievement (month)`, `% Forecast Achievement (quarter)`.

### A-15 · Promotions

- **Assumption:** promotion cost comes from `actual_cost_vnd` in SRC10 (OQ-10 asks for the cost source). The project keeps all 40 promotions, including 3 in status "Planned" that already have costs and 2024 dates (VND 453 million), assuming their status was not updated.
- **How effectiveness is measured:** average daily sales of the applicable products (matching channel and region) during the promotion are compared with an equally long period right before it. This is a preliminary estimate, not a causal measurement. 2 promotions starting in early January have no prior data and cannot be compared.
- **Affects:** `Promo Cost`, `Incremental Sales`, `Preliminary ROI`, `Uplift %`.

### A-16 · Data period and reporting date

- **Assumption:** data covers 2024 (01/01–31/12). The "reporting date" defaults to the last transaction date (31/12/2024) and can be changed on the dashboard. Metrics "as of the reporting date", such as churned customers and 30-day distributor alerts, use this date.
- **Affects:** `Reporting Date`, `Churned Customers (90 days)`, `Distributors Inactive 30 Days`, `Month-End Forecast`.

### A-17 · Orders before the customer joined

- **Assumption:** 638 sales lines dated before the customer's `join_date` are kept. The "new customer" month follows the first order, not the `join_date` month.
- **Affects:** `New Customers`.

## The 10 open questions of the BRD

| ID | Question | How the project handles it | Assumption |
| --- | --- | --- | --- |
| OQ-01 | Fiscal or calendar year? | **Answered in the BRD (section 3.1):** both, fiscal year 01/09–31/08. The dashboard has slicers for both | A-02 |
| OQ-02 | Is the "same period" based on matching days or the whole month? | **Answered in the BRD (section 3.1):** matching days; if this year has 29/02, the prior year ends on 28/02. Period comparison table on A01 and B01; no prior-year data yet | A-13 |
| OQ-03 | Definition of new, returning and churned customers | Based on `join_date` and a 90-day threshold | A-06 |
| OQ-04 | Source of inventory data | Out of scope | A-13 |
| OQ-05 | Reorder point of each product | Out of scope | A-13 |
| OQ-06 | Format of the distributor target file | File not available; 280 bn is the direct sales target only | A-01, A-13 |
| OQ-07 | Fill rate by line or by order? | By quantity | A-07 |
| OQ-08 | Targets by month, week or working day? | By month; forecast by calendar day | A-14 |
| OQ-09 | Definition of slow-moving stock | Out of scope | A-13 |
| OQ-10 | Where is promotion cost stored? | `actual_cost_vnd` in SRC10 is used | A-15 |

## When the business answers

1. Update the measures listed under "Affects" (and the related SQL file if needed).
2. Run `python run_pipeline.py --from silver` and refresh Power BI.
3. Change the status in the summary table to "Confirmed", with the date and the person who confirmed.

## Design notes

1. `download_file_as_bytes(file_id)` loads the whole file into RAM. This is fine for the current sources, but very large files may run out of memory.
2. The 7 lineage columns repeat on every raw row and increase table size; in return, each row can be traced to its file, sheet and load.
3. `ensure_raw_columns`: when a source file gains columns, the loader adds them to the raw table and records it in `raw.ingest_log.schema_change`, so no code change is needed.
4. The 10 sources are configured in one TOML file (`01_ingestion/config/sources.toml`) instead of one Python script per file.
5. Sheets are selected by their required columns (`required_columns`), not by name, because sheet names change easily; adding v3 needs no code change either.
6. `dim_employees` uses SCD Type 2: 114 employees + 13 changes (5 transfers, 8 resignations) = 127 rows, plus 1 unknown row = 128 rows.
