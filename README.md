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

## Background

VietDist distributes fast-moving consumer goods in three regions through a direct sales team and a distributor network. Sales, target, HR and promotion data are spread across 10 CSV and Excel files, while targets are revised mid-year and employees may move between regions.

The project brings these sources into a PostgreSQL data warehouse and builds a Power BI dashboard around one question:

> **Why did 2024 reach only half of the plan, and what should change before setting the 2025 plan?**

## Key results

| Metric | Result | Meaning |
| --- | ---: | --- |
| Plan achievement | **49.5%** | Direct sales reached 138.72 of VND 280 bn; every month stayed at 47–51% |
| Shortfall in the South | **64%** | 90.5 of the VND 141.3 bn shortfall |
| Customers per sales rep | **10.4 and 38.4** | The South and the Central region differ almost 4 times, while the average target per rep differs only about 1.3 times |
| Achievement if targets are split by customers | **47–60%** | The gap between regions narrows considerably from the current 36–111% |
| On-time fill rate | **34.4%** | Distributors receive 84.8% of the ordered quantity, but only 40.6% of lines arrive on time |
| Promotion cost | **VND 7.74 bn** | Median uplift of −5.1% in direct sales and +1.5% in distribution |

> [!IMPORTANT]
> The shortfall is linked to how targets are split more than to selling ability. The Central region reaches 98.8% of plan and the South only 33.2%, but a rep in the Central region serves almost four times as many customers. This is an association observed in the data; more years are needed to confirm the cause.

## Recommendations

1. **Split 2025 targets by customer portfolio** instead of nearly equal shares per head.
2. **Review the 2-day delivery promise.** With a 4-day promise, the on-time fill rate rises from 34.4% to 68.3% at the same delivery capacity. The new promise needs customer agreement.
3. **Evaluate promotions with a control group** before approving the next budget.

> [!WARNING]
> These figures assume that the VND 280 bn target covers the direct sales channel only ([A-01](docs/06_assumptions_log.md)). The Executive Board needs to confirm this assumption.

## Dashboard

The report has 8 pages from the BRD, one summary page, two drill-through pages and one tooltip. Main titles state the conclusion and change with the filters.

| Page | Question | BRD |
| --- | --- | --- |
| 00. Executive Summary | Did both channels reach the plan, and what comes first? | Added |
| A01. Sales Performance Overview | How do regions, teams and employees perform against target? | BR-A-01 |
| A02. Sales Plan by Version | How do actuals compare with each plan version? | BR-A-02 |
| A03. Customer & Product Analysis | Who generates revenue, and who may churn? | BR-A-03 |
| A04. Sales Employee Journey | Who grows, who declines, and why? | BR-A-04 |
| B01. Distribution Channel Overview | How do orders and service levels develop? | BR-B-01 |
| B02. Distributor Performance | Which distributors grow, decline or receive late deliveries? | BR-B-02 |
| B03. Inventory & Order Forecast | Which products move fast or slowly? *No inventory source yet* | BR-B-03 |
| B04. Promotions & Effectiveness | Do promotions raise sales? | BR-B-04 |

Data access follows 5 roles (RLS): executives, regional managers, team leads, sales staff and distributor managers. Setup and checks are described in [03_power_bi](03_power_bi/README.md).

## Architecture

```mermaid
flowchart LR
    A[Google Drive<br/>10 sources] -->|Python| B[(Bronze<br/>raw)]
    B -->|SQL| C[(Silver<br/>staging)]
    C -->|SQL| D[(Gold<br/>dwh)]
    D --> E[15 views<br/>dwh.v_*]
    E --> F[Power BI]
    classDef src fill:#E8EEF4,stroke:#5B7083,color:#12304F
    classDef bronze fill:#F3DFC8,stroke:#A8672A,color:#4A2B0C
    classDef silver fill:#E6E9EC,stroke:#7B8794,color:#2B333B
    classDef gold fill:#FBEFC3,stroke:#B8901B,color:#4D3B05
    class A,E,F src
    class B bronze
    class C silver
    class D gold
```

| Layer | Role |
| --- | --- |
| **Bronze** | Stores the original data as text, with lineage columns and a load log. Unchanged files are skipped |
| **Silver** | Cleans and casts data, reading only the latest successful load |
| **Gold** | Star schema with 6 dimensions, 4 facts, 2 bridges and 3 marts |
| **Serving** | Gives Power BI only the columns it needs, without addresses, phone numbers and tax codes |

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

**5. Open the dashboard:** open `03_power_bi/viet_dist.pbip` and select Refresh.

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
│   ├── ELT_dwh/             Gold and Power BI views
│   └── tests/               data quality tests
├── 03_power_bi/             dashboard in PBIP format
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
