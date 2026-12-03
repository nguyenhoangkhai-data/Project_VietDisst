# 04 · KPI definitions

How the main metrics are calculated, with 2024 values reconciled against PostgreSQL. The full DAX code is in the `_Measures` table.

## Conventions

- Amounts are in VND; measures ending in `(bn)` or `(m)` are for display only.
- Data covers 2024. "Today" is the *Reporting date* slicer, 31/12/2024 by default.
- The fiscal year runs from 01/09 to 31/08 of the next year.
- Ratios are always recalculated from numerator and denominator, never averaged.

## KPI table

| KPI | Calculation | 2024 | BRD |
| --- | --- | ---: | --- |
| Net Revenue | Revenue of Delivered lines − processed returns | 138.72 bn | A-01 |
| Target | Latest version in effect each month (months 1–6: v1, months 7–12: v2) | 280.00 bn | A-01, A-02 |
| % Achievement | Net revenue ÷ target | 49.5% | A-01 |
| % Forecast Achievement (month), (quarter) | Forecast ÷ target, where forecast = revenue to the reporting date ÷ days elapsed × days in the period | 49.2%, 48.9% | A-01 |
| New Customers | Joined from 01/01/2024, first order in the period | 67 | A-03 |
| Churned Customers (90 days) | No order in 90 days | 302 | A-03 |
| On-Time Fill Rate | Quantity delivered on time ÷ quantity ordered | 34.4% | B-01 |
| Quantity Fill Rate | Quantity delivered ÷ quantity ordered | 84.8% | B-01 |
| Order Value | `ordered_amount` of non-cancelled lines | 167.46 bn | B-01 |
| Shipped per Day | Quantity shipped ÷ days in the period | 38,691 | B-03 |
| Promo Cost | `actual_cost_vnd` | 7.74 bn | B-04 |
| Preliminary ROI | Incremental sales ÷ promotion cost | −3.5% | B-04 |

## Calculation choices

**Returns.** Only returns with status "Đã xử lý" (processed) are deducted, in the month of the return date rather than the order date, so closed months do not change. Returns still in process are shown separately and not deducted.

**Targets.** Set per employee and month, so they are blank when filtering by product or viewing weeks and days. When a specific version is selected, revenue only counts the months in which that version has a target. A forecast of 95% or more is considered on track; the dashboard shows the forecast % without coloring by this threshold.

**Customers.** New customers are based on `join_date`, because the data starts in 2024. Using the first order in the data would make almost every customer "new" in January. The churn threshold is 90 days because each customer places 27 orders a year on average.

**Fill rate.** Calculated by quantity, not by line, because no line is delivered at 100%. By line the result would be 0%. Cancelled lines are excluded. The promised date is always the order date + 2, while actual delivery takes 1–5 days, so only about 40% of lines are on time.

**Promotions.** Average daily sales during the promotion are compared with an equally long period right before it. This is an estimate, not a causal measurement, because of seasonality and overlapping promotions.

**Year-over-year.** Compared with the same number of days last year, up to the reporting date. There is no 2023 data, so the table shows "No data"; values appear once data is loaded.

Assumptions to be confirmed by the business are in `06_assumptions_log.md`.
