# Power BI dashboard (PBIP)

The dashboard is stored in PBIP format: the semantic model in TMDL and the report in PBIR. Everything is text, so changes can be reviewed with `git diff`.

```
03_power_bi/
├── viet_dist.pbip                 open this file with Power BI Desktop
├── viet_dist.SemanticModel/       semantic model (TMDL)
│   └── definition/
│       ├── model.tmdl, database.tmdl, expressions.tmdl (parameters PG_Server, PG_Database)
│       ├── relationships.tmdl     21 relationships, all single-direction
│       ├── roles/                 5 RLS roles
│       └── tables/                15 tables from views dwh.v_* and 6 calculated tables (Plan Version, Report Date, SLA Scenario, Top N, Period Comparison, _Measures); 184 measures, 125 columns
└── viet_dist.Report/              report (PBIR), 12 pages
```

## First run

1. Update **Power BI Desktop** to the latest version (PBIP and PBIR have been GA since 9/2026).
2. Run the pipeline first so that the database has all 15 views `dwh.v_*`: `python run_pipeline.py`.
3. Open `viet_dist.pbip`. The parameter `PG_Database` must match `DB_NAME` in `.env` (default `vietdist_dw_fix`), and `PG_Server` must match `DB_HOST:DB_PORT` (default `localhost:5432`). Change them in *Transform data › Edit parameters* if needed.
4. Select *Refresh*. When Power BI asks for credentials, choose **Database** and enter the PostgreSQL user and password. They are stored on the machine, not in the files.
5. For a .pbix file: *File › Save as* and choose `.pbix`.

## Language

Measures, pages and visuals are in English. Source values such as region names, return status and promotion types stay in Vietnamese. Labels created by the project (position group, promotion channel, change type) are translated in Power Query when the data is loaded.

## Pages

The 8 pages A01–B04 match the 8 reports in the BRD. There is also a summary page, 2 drill-through pages and 1 tooltip.

| Page | Question | BRD requirement |
| --- | --- | --- |
| 00. Executive Summary | Did both channels reach the 2024 plan, and what comes first? Outside the BRD, with buttons to the 8 reports | — |
| A01. Sales Performance Overview | How do regions, teams and employees perform against target? Where will the month and quarter end? How do they compare with last year? | BR-A-01 |
| A02. Sales Plan by Version | How do actuals compare with each plan version, and which version applies in each month? | BR-A-02 |
| A03. Customer & Product Analysis | Which customers and products contribute most, in and outside promotions? Who may churn? | BR-A-03 |
| A04. Sales Employee Journey | How does each employee sell across region and team periods? Who grows, who declines, and why? | BR-A-04 |
| B01. Distribution Channel Overview | How do orders develop by channel, who orders most, who has not ordered for over 30 days, is delivery on time? | BR-B-01 |
| B02. Distributor Performance | Is each distributor growing or declining, and is delivery on time? Distributor targets are not available | BR-B-02 |
| B03. Inventory & Order Forecast | How fast do goods move? Inventory, days of supply and reorder point have no data yet, as stated on the page | BR-B-03 |
| B04. Promotions & Effectiveness | Do promotions raise sales versus before, and what is the preliminary ROI? | BR-B-04 |
| Employee Detail | Journey and forecast of one employee, opened by drill-through from A01 | BR-A-01, BR-A-04 |
| Distributor Detail | Trend, service level and order list of one distributor, opened by drill-through from B01 | BR-B-02 |
| Employee Tooltip | Shown when hovering over an employee on A04 | — |

BRD pages share one layout: title with the BR code, filters, conclusion, KPI cards, 2 main charts, details and footer. Metrics required by the BRD but missing in the sources appear as yellow "Missing data" cards or frames instead of made-up figures. Slicers with the same name (Region, Team, Employee, Product, Period, Reporting date, Channel) are synced across pages.

Page titles and many chart titles are DAX measures (folder *8. Titles and Notes*), so the conclusions change with the filters.

## Checking row-level security (RLS)

In *Modeling › View as › Other user*, enter the email of an employee in the sample data and choose a role:

| Role | Filter | Test email |
| --- | --- | --- |
| Executives | No filter | — |
| Regional Managers | Region of the signed-in user, for both employees and distributors | email of an Area Manager |
| Team Leads | Team of the signed-in user | email of a Sales Supervisor |
| Sales Staff | Only that employee's data | `emp1018@vietdist.com.vn` |
| Distributor Managers | Distributors assigned to that supervisor | email of a Sales Supervisor |

A supervisor is both a team lead and a distributor manager and should be given both roles. When a user has several roles, Power BI combines their permissions.
