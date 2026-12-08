<p align="center">
  <img src="docs/images/banner.svg" alt="VietDist: sales and distribution analytics" width="100%">
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Python-3.12-3776AB?style=flat-square&logo=python&logoColor=white" alt="Python 3.12">
  <img src="https://img.shields.io/badge/PostgreSQL-16-4169E1?style=flat-square&logo=postgresql&logoColor=white" alt="PostgreSQL 16">
  <img src="https://img.shields.io/badge/Power_BI-PBIP-F2C811?style=flat-square&logo=data:image/svg%2bxml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCAyNCAyNCIgZmlsbD0iI2ZmZiI%2BPHJlY3QgeD0iMyIgeT0iMTIiIHdpZHRoPSI1IiBoZWlnaHQ9IjEwIiByeD0iMSIvPjxyZWN0IHg9IjkuNSIgeT0iNyIgd2lkdGg9IjUiIGhlaWdodD0iMTUiIHJ4PSIxIi8%2BPHJlY3QgeD0iMTYiIHk9IjIiIHdpZHRoPSI1IiBoZWlnaHQ9IjIwIiByeD0iMSIvPjwvc3ZnPg%3D%3D" alt="Power BI PBIP">
  <img src="https://img.shields.io/badge/Architecture-Medallion-D9822B?style=flat-square&logo=data:image/svg%2bxml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCAyNCAyNCIgZmlsbD0iI2ZmZiI%2BPHBhdGggZD0iTTUgMWg1bDMgNy00IDJ6TTE5IDFoLTVsLTEuNTAwIDMuNTAwTDE1IDEweiIvPjxwYXRoIGZpbGwtcnVsZT0iZXZlbm9kZCIgZD0iTTEyIDlhNyA3IDAgMSAwIDAgMTQgNyA3IDAgMCAwIDAtMTR6bTAgMy41MDBhMy41MDAgMy41MDAgMCAxIDEgMCA3IDMuNTAwIDMuNTAwIDAgMCAxIDAtN3oiLz48L3N2Zz4%3D" alt="Medallion architecture">
</p>

# VietDist · Sales and Distribution Analytics

<p align="center">
  <a href="03_power_bi/viet_dist.pdf"><b>View the PDF</b></a> ·
  <a href="03_power_bi/viet_dist.pbix"><b>Download the .pbix</b></a> ·
  <a href="03_power_bi/README.md"><b>Power BI technical notes</b></a>
</p>

## Table of contents

1. [Background](#background)
2. [Dashboard](#dashboard)
   - [00. Executive Summary](#00-executive-summary)
   - [A01. Sales Performance Overview](#a01-sales-performance-overview)
   - [A02. Sales Plan by Version](#a02-sales-plan-by-version)
   - [A03. Customers and Products](#a03-customers-and-products)
   - [A04. Sales Employee Journey](#a04-sales-employee-journey)
   - [B01. Distribution Channel Overview](#b01-distribution-channel-overview)
   - [B02. Distributor Performance](#b02-distributor-performance)
   - [B03. Inventory and Order Forecast](#b03-inventory-and-order-forecast)
   - [B04. Promotions and Effectiveness](#b04-promotions-and-effectiveness)
3. [Architecture](#architecture)
4. [Data model](#data-model)
5. [Data quality](#data-quality)
6. [Getting started](#getting-started)
7. [Project structure](#project-structure)
8. [Limitations](#limitations)

## Background

VietDist distributes fast-moving consumer goods in three regions through a direct sales team and a distributor network. Sales, target, HR and promotion data are spread across 10 CSV and Excel files, while targets are revised mid-year and employees may move between regions.

The project brings these sources into a PostgreSQL data warehouse and builds a Power BI dashboard around one question:

> **Why did 2024 reach only half of the plan, and what should change before setting the 2025 plan?**

> [!WARNING]
> All figures assume that the VND 280 bn target covers the direct sales channel only ([A-01](docs/06_assumptions_log.md)). The Executive Board needs to confirm this assumption.

## Dashboard

The report has 8 pages from the BRD, one summary page, two drill-through pages and one tooltip page. Main titles are DAX measures, so the conclusion on each page changes with the filters. The figures below are read with the reporting date set to 31/12/2024 and no other filter.

Data access follows 5 roles (RLS): executives, regional managers, team leads, sales staff and distributor managers. The model, DAX and interactive features are described in [03_power_bi](03_power_bi/README.md).

### 00. Executive Summary

*Did both channels reach the 2024 plan, where is the shortfall, and what should change in 2025?*

![Executive Summary](docs/images/dashboard/00_executive_summary.png)

**Insights**

- Direct sales reached VND 138.7 bn, only **49.5%** of the VND 280 bn plan.
- Achievement stayed between 47% and 51% in every month. The gap comes from how the plan was set, not from one weak period.
- The regions differ sharply: the Central region reached 98.8% of plan, the North 45.9% and the South 33.2%. The South alone accounts for VND 90.5 bn of the VND 141.3 bn shortfall, or about 64%.
- The distribution channel delivered VND 142.0 bn, but only **34.4%** of the ordered quantity arrived complete and on time.

**Recommendations**

- Set the 2025 targets by customer portfolio rather than in nearly equal shares per sales rep (see [A04](#a04-sales-employee-journey)).
- Review the 2-day delivery promise to distributors before tightening any distribution KPI (see [B02](#b02-distributor-performance)).
- Hold the next promotion budget until promotions can be measured against a control group (see [B04](#b04-promotions-and-effectiveness)).

### A01. Sales Performance Overview

*How do regions, teams and employees perform against target, and where will the period end?*

![A01. Sales Performance Overview](docs/images/dashboard/a01_sales_performance.png)

**Insights**

- Revenue reached VND 138.7 bn against a VND 280 bn target. Achievement is the same against the initial and the current plan (49.5%), so the mid-year revision did not change the overall picture.
- Month-end and quarter-end forecasts are 49.2% and 48.9%, in line with the full-year result. The run rate does not suggest a late recovery.
- No region is on target. The South contributes the largest part of the shortfall.
- Returns are small (VND 1.1 bn, about 48,000 units) and do not explain the gap.
- The sample contains no 2023 data, so year-over-year growth cannot be measured yet.

**Recommendations**

- Track the month-end forecast weekly, so that a region falling behind is visible during the month rather than after it closes.
- Use the drill-through to Employee Detail to review the reps furthest below target together with their team leads.
- Load 2023 sales before the 2025 review so that growth can be compared with the prior year.

### A02. Sales Plan by Version

*How do actuals compare with each plan version, and which version applies in each month?*

![A02. Sales Plan by Version](docs/images/dashboard/a02_plan_by_version.png)

**Insights**

- The plan was revised once: v1 was issued on 05/01/2024 and v2 on 03/07/2024 for the second half. The total stayed at VND 280 bn.
- The revision moved target **away from** the region that was meeting it: the Central region lost VND 4.8 bn, while the North gained VND 3.3 bn and the South VND 1.4 bn.
- Under v2, the Central region reached 107.8% in the second half, while the North reached 43.1% and the South 32.8%. The regions that were already behind received even higher targets.
- Every version is kept, so the plan in effect on any date can still be traced.

**Recommendations**

- Base mid-year revisions on what each region can deliver, measured by customers and the run rate in the first half, rather than on the size of its gap.
- Write down the reason for every new version. The version history is already in place, but the reasoning behind each change is not recorded.

### A03. Customers and Products

*Which customers and products generate the most revenue, and who may churn?*

![A03. Customers and Products](docs/images/dashboard/a03_customers_products.png)

**Insights**

- 1,802 customers bought in 2024. Revenue is concentrated: the top 20% of customers bring in **73.6%** of revenue, and the two largest supermarkets alone account for 10.2%.
- 302 customers, about 1 in 6, have not bought for 90 days or more and count as churned.
- New customers arrive almost only at the start of the year: 46 of the 67 new customers came in January, and almost none after June.
- Returning customers are stable at roughly 880 to 1,170 a month.
- Promotions account for a small share of revenue in every category.

**Recommendations**

- Give each sales rep the list of their churned customers and plan a reactivation visit for each one.
- Assign the top 20% of customers to named account owners with a regular visit plan, since losing a few of them would hurt revenue badly.
- Set a monthly target for new customers. Acquisition slows to almost nothing after the first quarter.

### A04. Sales Employee Journey

*How does each employee sell across region and team periods, who grows, who declines, and why?*

![A04. Sales Employee Journey](docs/images/dashboard/a04_employee_journey.png)

**Insights**

- The three regions serve about the same number of customers, but the South has 56 sales reps and the Central region only 16. A rep in the South serves 10.4 customers on average, against 38.4 in the Central region.
- Targets are split almost equally per rep, so the South carries the largest target with the smallest customer base per person.
- The scatter chart shows a clear pattern: reps with more assigned customers reach a higher share of target.
- Splitting the same total target by customer count would bring every region to between 47% and 60%, instead of the current spread from 36% to 111%. Total achievement stays at 54%, so the split makes targets fairer without raising total sales.
- Revenue fell 1.1% from the first to the second half. Most of the reps with the steepest declines work in the South.

> [!IMPORTANT]
> This is an association observed in one year of sample data. More years are needed to confirm that the way targets are split causes the gap.

**Recommendations**

- Split 2025 targets by each rep's customer portfolio instead of by headcount.
- Review the size of the South sales team against its customer base. Either reassign customers or move part of the team to growing new customers.
- Review the reps on the declining list with their team leads, starting with the South.

### B01. Distribution Channel Overview

*How do orders develop by channel, who orders most, who stopped ordering, and is delivery on time?*

![B01. Distribution Channel Overview](docs/images/dashboard/b01_distribution_overview.png)

**Insights**

- 125 distributors placed 8,000 orders worth VND 167.5 bn, and VND 142.0 bn of that was delivered.
- 84.8% of the ordered quantity arrives, but only 40.6% of order lines arrive on time. Measured the BRD way, the on-time fill rate is 34.4%.
- Traditional Trade takes 42% of delivered value, E-commerce 31% and Modern Trade 27%. The mix barely changes from month to month.
- Order value peaks in January and December and dips in February, following the Tet season.
- One distributor has placed no order for more than 30 days.

**Recommendations**

- Contact the inactive distributor this week and find out why ordering stopped.
- Plan stock and delivery capacity ahead of the December–January peak, when late deliveries would affect the most orders.
- Report quantity fill rate and on-time fill rate side by side, since the gap between them shows that timing, not quantity, is the main problem.

### B02. Distributor Performance

*Is each distributor growing or declining over time, and is delivery on time?*

![B02. Distributor Performance](docs/images/dashboard/b02_distributor_performance.png)

**Insights**

- 28 distributors dropped by more than 20% in delivered value in the second half.
- Month-to-month changes per distributor are very large in both directions, so ordering is lumpy rather than steady.
- On-time delivery is between 39% and 42% in every region and channel. The problem is common to the whole network, not limited to a few distributors.
- Orders are promised within 2 days, but actual lead time is spread evenly from 1 to 5 days, with an average of 3.0 days.
- With the same delivery capacity, the on-time fill rate would be 51.6% with a 3-day promise, 68.3% with 4 days and 84.8% with 5 days.

**Recommendations**

- Agree on a realistic delivery promise with distributors, for example 4 days, or invest in logistics to reach the current 2-day promise. A promise that is missed 6 times out of 10 damages trust.
- Review the 28 declining distributors with the account managers and separate real losses from normal order timing.
- Set distributor targets. They do not exist in the sources, so performance can only be compared with the past, not with a plan.

### B03. Inventory and Order Forecast

*How fast do goods move, how long will stock last, and when should goods be reordered?*

![B03. Inventory and Order Forecast](docs/images/dashboard/b03_inventory_forecast.png)

**Insights**

- About 14 million units were shipped in 2024, or about 38,700 units a day across 92 products.
- Food and beverages make up about two-thirds of daily shipments. The three regions ship almost the same volume.
- Even the 15 slowest-moving products ship about 376 to 403 units a day, so no product stands out as dead stock.
- None of the 10 sources contains inventory, so current stock, days of supply and reorder point cannot be calculated (open questions OQ-04, OQ-05 and OQ-09 in the BRD).

**Recommendations**

- Add an inventory source, at least a monthly stock snapshot per product and warehouse. Days of supply is then simply stock divided by units shipped per day, which the page already calculates.
- Agree on safety stock rules by product and season with the supply team before setting reorder points.

### B04. Promotions and Effectiveness

*Do promotions raise sales compared with the period before, and what is the preliminary return?*

![B04. Promotions and Effectiveness](docs/images/dashboard/b04_promotions.png)

**Insights**

- 40 promotions cost VND 7.7 bn out of a VND 9.6 bn budget.
- Promotion periods brought VND 12.4 bn in sales, but measured per day they sold no more than the period before. The median uplift is −2.3% overall: −5.1% in direct sales and +1.5% in distribution. The preliminary ROI is −3.5%.
- Higher spending does not bring higher sales: the scatter chart shows no link between cost and uplift.
- By type, volume discounts (+VND 0.4 bn) and free gifts (+VND 0.1 bn) show small gains, while direct price cuts, loyalty points and combo deals show negative incremental sales.

**Recommendations**

- Hold the next promotion budget until each promotion can be measured against a control group of comparable customers or regions.
- Pause the promotion types with negative incremental sales and use volume discounts for the next test.
- Limit how often the same product is promoted. Some products ran in 5 to 7 promotions during the year.

> [!NOTE]
> Uplift compares average daily sales during a promotion with the period before it. It is a preliminary estimate, not a causal measurement.

## Architecture

The pipeline follows the Medallion architecture with three layers in PostgreSQL. Python loads the sources into Bronze, and SQL builds Silver and Gold.

```mermaid
flowchart LR
    A[Google Drive<br/>10 sources] -->|Python| B[(Bronze<br/>raw)]
    B -->|SQL| C[(Silver<br/>staging)]
    C -->|SQL| D[(Gold<br/>dwh)]
    D -->|15 views dwh.v_*| F[Power BI]
    classDef src fill:#E8EEF4,stroke:#5B7083,color:#12304F
    classDef bronze fill:#F3DFC8,stroke:#A8672A,color:#4A2B0C
    classDef silver fill:#E6E9EC,stroke:#7B8794,color:#2B333B
    classDef gold fill:#FBEFC3,stroke:#B8901B,color:#4D3B05
    class A,F src
    class B bronze
    class C silver
    class D gold
```

| Layer | Schema | Role |
| --- | --- | --- |
| **Bronze** | `raw` | Stores the original data as text, with lineage columns and a load log. Unchanged files are skipped |
| **Silver** | `staging` | Cleans and casts data, reading only the latest successful load |
| **Gold** | `dwh` | Star schema with 6 dimensions, 4 facts, 2 bridges and 3 marts, plus 15 views `dwh.v_*` for Power BI |

The 15 views are created by the last pipeline step (`serving`), but they live in the Gold schema and are not a separate layer. They give Power BI only the columns it needs and leave out addresses, phone numbers and tax codes.

## Data model

![Relationship diagram](docs/images/erd.png)

Details in [03_data_model](docs/03_data_model.md).

- **Employee history (SCD Type 2):** sales before a transfer stay with the old region.
- **Versioned targets:** the full history is kept, and the plan in effect can be looked up for any date.
- **Returns:** deducted in the return month and attributed to the employee and region of the original sale.
- **Many-to-many relationships:** bridges link promotions with products and customers with employees.

## Data quality

The test suite has 33 SQL queries. With the sample data, the recorded result is **25 passed, 8 warnings, 0 failed**. Warnings are known issues in the sources:

- 1,740 cancelled order lines still carry delivered quantity and are excluded from the fill rate.
- 168 lines have an on-time flag that conflicts with the dates; the status is recalculated from delivery and promised dates.
- 4,192 lines were sold by someone other than the assigned employee; revenue goes to the actual seller.

The full list is in [05_data_issues](docs/05_data_issues.md).

## Getting started

Requirements: Python 3.12, PostgreSQL 16, Power BI Desktop and a Google service account with read access to the data folder.

**1. Set up the environment**

```powershell
python -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
copy .env.example .env
```

**2. Configure:** fill in the PostgreSQL settings and `GDRIVE_FOLDER_ID` in `.env`, and place the service account key at `.credentials/service_account.json`.

**3. Run the pipeline**

```powershell
python run_pipeline.py                # all steps
python run_pipeline.py --from silver  # rerun from Silver
python run_pipeline.py --only serving # rebuild the Power BI views only
```

**4. Test:** run each query in `02_sql_analytics/tests/` with DBeaver. Queries in part A must return 0 rows.

**5. Open the dashboard:** open `03_power_bi/viet_dist.pbip` and select Refresh. To look at the report without setting up the database, open `03_power_bi/viet_dist.pbix` or the PDF export instead.

> [!TIP]
> If Power BI reports a missing column or view, run `python run_pipeline.py --only serving` again and refresh. If it cannot connect, check `PG_Server` and `PG_Database` in *Transform data › Edit parameters*.

## Project structure

```text
├── run_pipeline.py          runs the whole pipeline
├── 00_setup/                creates the database, schemas and log tables
├── 01_ingestion/            reads Google Drive, loads Bronze
├── 02_sql_analytics/
│   ├── _profiling/          source data profiling
│   ├── ELT_staging/         Silver
│   ├── ELT_dwh/             Gold and the Power BI views
│   └── tests/               data quality tests
├── 03_power_bi/             dashboard (PBIP source, .pbix and PDF export)
├── docs/                    documentation
└── asset/                   project brief, BRD, sample data
```

| Document | Content |
| --- | --- |
| [01_raw_data_description](docs/01_raw_data_description.md) | Description of the 10 data sources |
| [02_power-bi_data_description](docs/02_power-bi_data_description.md) | Gold data dictionary and the columns used by Power BI |
| [03_data_model](docs/03_data_model.md) | Data layers, relationships, SCD2, plan versions |
| [04_kpi_definitions](docs/04_kpi_definitions.md) | KPI definitions and calculations |
| [05_data_issues](docs/05_data_issues.md) | Source data issues and how they are handled |
| [06_assumptions_log](docs/06_assumptions_log.md) | 16 assumptions and the open questions of the BRD |
| [07_design_thinking_ver1](docs/07_design_thinking_ver1.xlsx) | Design Thinking before building the dashboard |

### Design Thinking

Before the dashboard was built, the problem was analyzed from the viewer's needs and the metrics to measure to the layout of each page group.

![Design Thinking journey](docs/images/design_thinking/en/dt_01_overview.png)

<details>
<summary><b>Empathize:</b> understanding the decision maker</summary>

![Empathize](docs/images/design_thinking/en/dt_02_empathize.png)

</details>

<details>
<summary><b>Define:</b> two guiding metrics and four points of view</summary>

![Define](docs/images/design_thinking/en/dt_03_define.png)

</details>

<details>
<summary><b>Ideate:</b> sketching the page groups</summary>

![Ideate](docs/images/design_thinking/en/dt_04_ideate.png)

</details>

## Limitations

- The sample data covers 2024 only and some patterns are unusually uniform, so the results do not represent real market behavior.
- Prior-year data, distributor targets and inventory are not available. The dashboard marks the missing parts and uses no made-up figures.
- Promotion effectiveness compares sales before and during the promotion; it is not a causal measurement.
- Customer counts per employee come from the assignment table, so comparisons between regions are approximate.
