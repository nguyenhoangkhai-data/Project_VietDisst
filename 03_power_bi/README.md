# Power BI Report · VietDist Sales and Distribution

<p align="center">
  <img src="../docs/images/dashboard/00_executive_summary.png" alt="Executive Summary page" width="100%">
</p>

<p align="center">
  <a href="viet_dist.pdf"><b>PDF export</b></a> ·
  <a href="viet_dist.pbix"><b>.pbix file</b></a> ·
  <a href="viet_dist.pbip"><b>PBIP project</b></a> ·
  <a href="../docs/04_kpi_definitions.md"><b>KPI definitions</b></a>
</p>

The report answers one question for the Executive Board: **why did 2024 reach only half of the sales plan, and what should change before the 2025 plan is set?** It covers both sales channels: direct sales to retail customers (part A) and orders from the distributor network (part B). Each of the 8 BRD reports has its own page, and an executive summary page links them together.

## At a glance

| Item | Count |
| --- | ---: |
| Report pages | 9 main pages, 2 drill-through pages, 1 tooltip page |
| Tables | 15 loaded from the `dwh.v_*` views, 6 calculated |
| Relationships | 21, all single-direction, none inactive |
| DAX measures | 184, grouped into 9 display folders |
| Row-level security roles | 5 |
| Data | Sample data for calendar year 2024, refreshed from PostgreSQL |

## Table of contents

1. [Report pages](#report-pages)
2. [Interactive features](#interactive-features)
3. [Semantic model](#semantic-model)
4. [DAX examples](#dax-examples)
5. [Row-level security](#row-level-security)
6. [Opening the report](#opening-the-report)
7. [Design choices](#design-choices)
8. [Folder structure](#folder-structure)

## Report pages

Every BRD page follows the same layout from top to bottom: title with the BR code and the business question, filters, a one-line conclusion, KPI cards, two main charts, then detail tables. The conclusion line and most chart titles are DAX measures, so the text changes with the filters instead of staying fixed to the full-year figures.

Screenshots, insights and recommendations for each page are in the [main README](../README.md#dashboard). The table below lists what each page contains.

| Page | BRD | Main visuals | Interactions |
| --- | --- | --- | --- |
| [00. Executive Summary](../README.md#00-executive-summary) | Added | 6 KPI cards, monthly revenue of both channels against plan, achievement by region, 3 recommendations | Buttons to the 8 report pages |
| [A01. Sales Performance Overview](../README.md#a01-sales-performance-overview) | BR-A-01 | 9 KPI cards with month-end and quarter-end forecast, actual vs target by month, period-to-date vs prior year, results matrix | Plan version slicer, drill-down to week and day, drill-through to Employee Detail |
| [A02. Sales Plan by Version](../README.md#a02-sales-plan-by-version) | BR-A-02 | Actual vs each plan version, version history, version in effect by month, current vs initial plan by region | One column per version, added automatically for new versions |
| [A03. Customers and Products](../README.md#a03-customers-and-products) | BR-A-03 | Returning and new customer trends, top customers with running share, category revenue in and out of promotions, slowest products, longest inactive customers | Top N parameter (10, 20, 50) |
| [A04. Sales Employee Journey](../README.md#a04-sales-employee-journey) | BR-A-04 | Region and team periods (SCD Type 2), monthly trend per employee, H2 vs H1 change, customers vs achievement scatter, what-if target split | Employee Tooltip on hover |
| [B01. Distribution Channel Overview](../README.md#b01-distribution-channel-overview) | BR-B-01 | 8 KPI cards, order value by channel, channel mix, period-to-date vs prior year, distributor ranking, inactive alert | Drill-down to week and day, drill-through to Distributor Detail |
| [B02. Distributor Performance](../README.md#b02-distributor-performance) | BR-B-02 | Month-over-month heat map per distributor, on-time rate by region and channel, lead time distribution, SLA scenario | What-if parameter for the promised lead time |
| [B03. Inventory and Order Forecast](../README.md#b03-inventory-and-order-forecast) | BR-B-03 | Quantity shipped by month, units per day by category and region, slowest-moving products, missing data cards | Expand category to product |
| [B04. Promotions and Effectiveness](../README.md#b04-promotions-and-effectiveness) | BR-B-04 | Cost vs uplift scatter, cost and incremental sales by type, promotion table with ROI, products in several promotions | Sales channel slicer, drill-down to products |
| Employee Detail | BR-A-01, BR-A-04 | Journey, monthly trend and forecast of one employee | Opened by drill-through from A01 |
| Distributor Detail | BR-B-02 | Trend, service level and order list of one distributor | Opened by drill-through from B01 |
| Employee Tooltip | | Short profile of one employee | Shown on hover in A04 |

## Interactive features

| Feature | How it works |
| --- | --- |
| Dynamic titles | 24 measures in the folder *8. Titles and Notes* write the conclusion and chart titles from the current filter context |
| Reporting date | A disconnected date table sets the "as of" date for month-to-date, forecasts, churn and inactive distributors |
| Calendar and fiscal periods | Most pages offer both a calendar and a fiscal period slicer. The fiscal year runs from 1 September to 31 August |
| Plan version | The *Plan version* slicer on A01 compares actuals with any target version |
| Top N | Field parameter with 10, 20 or 50 customers on A03 |
| SLA scenario | What-if parameter from 1 to 7 promised days, used on B02 |
| Drill-down | Monthly charts drill down to week and day; matrices expand from region to team to employee |
| Drill-through | Employee Detail from A01, Distributor Detail from B01 |
| Report page tooltip | Employee profile on A04 |
| Synced slicers | Slicers with the same name (Region, Team, Employee, Product, Period, Reporting date, Channel) keep their selection across pages |
| Navigation | Buttons on the summary page open each report; related pages link to each other (A01 ↔ A02, A04 → A01, B01 ↔ B02) |
| Missing data | Metrics required by the BRD but absent from the sources appear as shaded "Missing data" cards or notes |

## Semantic model

The model is a star schema built on the Gold layer of the warehouse. Power BI reads 15 views named `dwh.v_*`, which expose only the columns the report needs and leave out addresses, phone numbers and tax codes.

![Relationship diagram](../docs/images/erd.png)

| Group | Tables |
| --- | --- |
| Facts | `fact_sales`, `fact_returns`, `fact_targets`, `fact_distributor_orders` |
| Dimensions | `dim_date`, `dim_employees`, `dim_customers`, `dim_products`, `dim_distributors`, `dim_region`, `dim_promotions` |
| Bridges | `bridge_customer_employee`, `bridge_promotion_product` |
| Marts and security | `promotion_effect`, `security_users` |
| Calculated | `Plan Version`, `Report Date`, `SLA Scenario`, `Top N`, `Period Comparison`, `_Measures` |

All measures live in the `_Measures` table:

| Folder | Measures | Content |
| --- | ---: | --- |
| 1. Direct Sales | 14 | Revenue, returns, orders, promotion share, H1/H2 |
| 2. Targets and Forecast | 28 | Target by version, achievement, month-end and quarter-end forecast |
| 3. Time | 8 | Period-to-date, prior year, growth |
| 4. Customers and Allocation | 25 | New, returning and churned customers, Pareto, customers per rep |
| 5. Distribution | 26 | Fill rate, on-time delivery, lead time, SLA scenario |
| 6. Promotions | 16 | Cost, uplift, incremental sales, ROI |
| 7. Display (VND bn, m) | 30 | The same values scaled to billions or millions for cards and charts |
| 8. Titles and Notes | 24 | Dynamic titles and conclusions |
| 9. Inventory and Forecast (BR-B-03) | 10 | Shipping speed and slow movers |

Definitions and formulas for every KPI are in [04_kpi_definitions](../docs/04_kpi_definitions.md), and the layers behind the model are described in [03_data_model](../docs/03_data_model.md).

## DAX examples

**Month-end forecast.** Revenue to date is extended at the same daily pace to the end of the month. The same pattern is used for the quarter.

```dax
Month-End Forecast =
VAR d = [Reporting Date]
VAR mStart = DATE ( YEAR ( d ), MONTH ( d ), 1 )
VAR mEnd = EOMONTH ( d, 0 )
VAR luyKeThang = CALCULATE ( [Net Revenue], DATESBETWEEN ( dim_date[date], mStart, d ) )
VAR elapsed = DATEDIFF ( mStart, d, DAY ) + 1
VAR total = DATEDIFF ( mStart, mEnd, DAY ) + 1
RETURN
    DIVIDE ( luyKeThang, elapsed ) * total
```

**On-time fill rate under a different delivery promise.** The selected number of days from the `SLA Scenario` table replaces the current 2-day promise.

```dax
On-Time Fill Rate by SLA Scenario =
VAR n = SELECTEDVALUE ( 'SLA Scenario'[Promised Days], 2 )
RETURN
    DIVIDE (
        CALCULATE (
            SUM ( fact_distributor_orders[qty_delivered] ),
            fact_distributor_orders[is_cancelled] = FALSE (),
            fact_distributor_orders[lead_time_days] <= n
        ),
        CALCULATE (
            SUM ( fact_distributor_orders[qty_ordered] ),
            fact_distributor_orders[is_cancelled] = FALSE ()
        )
    )
```

**Dynamic chart title.** The best and the worst region are found in the current filter context and written into the title.

```dax
Title P1 Region =
VAR t =
    FILTER (
        ADDCOLUMNS ( VALUES ( dim_employees[region] ), "@p", [% Achievement] ),
        NOT ISBLANK ( [@p] ) && dim_employees[region] <> "Không xác định"
    )
VAR best = TOPN ( 1, t, [@p], DESC )
VAR worst = TOPN ( 1, t, [@p], ASC )
RETURN
    MAXX ( best, dim_employees[region] ) & " reaches "
        & FORMAT ( MAXX ( best, [@p] ), "0%", "en-US" ) & ", "
        & MAXX ( worst, dim_employees[region] ) & " only "
        & FORMAT ( MAXX ( worst, [@p] ), "0%", "en-US" ) & " of plan"
```

## Row-level security

Five roles filter the data by the signed-in user's email (`USERPRINCIPALNAME()`), which is looked up in `security_users` to find the user's region, team or distributors. To test a role, go to *Modeling › View as › Other user*, enter an employee email from the sample data and choose the role.

| Role | Sees | Test email |
| --- | --- | --- |
| Executives | All data | Any |
| Regional Managers | Employees and distributors in their own region | Email of an Area Manager |
| Team Leads | Their own team | Email of a Sales Supervisor |
| Sales Staff | Their own sales only, no distributor data | `emp1018@vietdist.com.vn` |
| Distributor Managers | Distributors assigned to them | Email of a Sales Supervisor |

A supervisor is both a team lead and a distributor manager and should receive both roles. When a user has several roles, Power BI combines their permissions.

## Opening the report

**Quick view:** open [viet_dist.pdf](viet_dist.pdf), or open [viet_dist.pbix](viet_dist.pbix) in Power BI Desktop to use the filters without setting up the database.

**Full setup with refresh:**

1. Install a recent version of Power BI Desktop that supports PBIP projects and the PBIR report format.
2. Run the pipeline from the project root so that PostgreSQL contains all 15 `dwh.v_*` views: `python run_pipeline.py`.
3. Open `viet_dist.pbip`. If needed, change the parameters in *Transform data › Edit parameters*: `PG_Server` must match `DB_HOST:DB_PORT` in `.env` (default `localhost:5432`), and `PG_Database` must match `DB_NAME` (default `vietdist_dw_fix`).
4. Select *Refresh*. When Power BI asks for credentials, choose **Database** and enter the PostgreSQL user and password. Power BI stores them on the local machine, not in the project files.

> [!TIP]
> If the project fails to open with an error about *Culture and Collation*, close Power BI Desktop, delete `viet_dist.SemanticModel/.pbi/cache.abf` and `localSettings.json`, then open the project again and refresh. Both files are local cache and are rebuilt automatically.

> [!NOTE]
> If Power BI reports a missing column or view, run `python run_pipeline.py --only serving` from the project root and refresh again.

## Design choices

- **One question per page.** The subtitle states the business question and the orange line below it gives the answer for the current filters.
- **Colors carry meaning.** Green means on target or growing, red means below target or declining, and orange marks conclusions. Missing data has its own shaded card. The two channels use two shades of green so they can sit in the same chart.
- **Same axis for both channels.** Direct sales, distribution and the plan share one axis in VND bn, so their sizes can be compared directly.
- **No invented figures.** Where the BRD asks for data that the sources do not contain (prior year, distributor targets, inventory), the page says so instead of showing a placeholder value.
- **Language.** Measures, pages and visuals are in English. Source values such as region names, customer types and promotion types stay in Vietnamese. Labels created by the project, such as position group, promotion channel and change type, are translated in Power Query.

## Folder structure

The project uses the PBIP format: the semantic model is stored as TMDL and the report as PBIR. Both are plain text, so every change can be reviewed with `git diff`.

```text
03_power_bi/
├── viet_dist.pbip                 open this file in Power BI Desktop
├── viet_dist.pbix                 single-file copy for quick viewing
├── viet_dist.pdf                  PDF export of the 9 main pages
├── viet_dist.SemanticModel/
│   └── definition/
│       ├── model.tmdl, database.tmdl
│       ├── expressions.tmdl       parameters PG_Server and PG_Database
│       ├── relationships.tmdl     21 relationships
│       ├── roles/                 5 RLS roles
│       └── tables/                21 tables, including _Measures
└── viet_dist.Report/
    └── definition/pages/          12 pages, one folder per page
```

The `.pbi` folder inside the semantic model holds a local data cache and user settings. It is rebuilt on each machine and is excluded from version control.
