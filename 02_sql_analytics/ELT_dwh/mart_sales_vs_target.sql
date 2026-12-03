-- mart_sales_vs_target · Thực tế so với chỉ tiêu. Grain: nhân viên × tháng.
-- Đọc từ fact và dim (không đọc staging). Dùng để đối soát số trên Power BI và phân tích bằng SQL.
--   doanh thu đã giao  = net_amount các dòng Delivered, theo tháng đặt hàng
--   hàng trả đã xử lý = return_amount phiếu "Đã xử lý", theo tháng trả hàng, gán cho nhân viên của dòng bán gốc
--   doanh thu thuần    = doanh thu đã giao − hàng trả đã xử lý   (BRD: Net Revenue = Gross Revenue − Returns)
--   chỉ tiêu           = phiên bản áp dụng của tháng (is_effective); kèm chỉ tiêu kế hoạch đầu năm
--                        (phiên bản có version_number nhỏ nhất) để so sánh. Không viết cứng tên phiên bản,
--                        nên có v3, v4 không phải sửa file này. So với từng phiên bản: đọc dwh.fact_targets.
-- Vùng/nhóm lấy theo phiên bản nhân viên còn hiệu lực tại ngày đầu tháng (SCD2).

DROP TABLE IF EXISTS dwh.mart_sales_vs_target CASCADE;

CREATE TABLE dwh.mart_sales_vs_target AS
WITH
sales AS (
    SELECT e.employee_id, d.month_start_date,
           SUM(f.net_amount) FILTER (WHERE f.is_delivered) AS delivered_revenue,
           SUM(f.quantity) FILTER (WHERE f.is_delivered) AS delivered_quantity,
           COUNT(DISTINCT f.order_id) FILTER (WHERE f.is_delivered) AS delivered_orders,
           COUNT(DISTINCT f.customer_key) FILTER (WHERE NOT f.is_cancelled) AS active_customers
    FROM dwh.fact_sales AS f
    JOIN dwh.dim_employees AS e USING (employee_key)
    JOIN dwh.dim_date AS d USING (date_key)
    GROUP BY e.employee_id, d.month_start_date
),
returns AS (
    SELECT e.employee_id, d.month_start_date,
           SUM(r.return_amount) FILTER (WHERE r.is_processed) AS processed_returns,
           SUM(r.return_amount) FILTER (WHERE r.status = 'Đang xử lý') AS pending_returns
    FROM dwh.fact_returns AS r
    JOIN dwh.dim_employees AS e USING (employee_key)
    JOIN dwh.dim_date AS d USING (date_key)
    GROUP BY e.employee_id, d.month_start_date
),
targets AS (
    SELECT employee_id, month_start_date,
           SUM(target_revenue) FILTER (WHERE is_effective) AS target_revenue,
           SUM(target_quantity) FILTER (WHERE is_effective) AS target_quantity,
           MAX(plan_version) FILTER (WHERE is_effective) AS applied_version,
           SUM(target_revenue) FILTER (WHERE version_number = (SELECT MIN(version_number) FROM dwh.fact_targets))
               AS target_revenue_initial
    FROM dwh.fact_targets
    GROUP BY employee_id, month_start_date
),
month_version AS ( -- phiên bản áp dụng của cả công ty trong tháng
    SELECT DISTINCT month_start_date, plan_version AS company_version
    FROM dwh.fact_targets
    WHERE is_effective
),
grain AS (
    SELECT employee_id, month_start_date FROM sales
    UNION SELECT employee_id, month_start_date FROM returns
    UNION SELECT employee_id, month_start_date FROM targets
)
SELECT
    g.employee_id,
    g.month_start_date,
    e.employee_key,
    e.full_name,
    e."position",
    e.region,
    e.team,
    mv.company_version,
    t.applied_version,
    t.target_revenue IS NOT NULL AS has_target,
    COALESCE(s.delivered_revenue, 0) AS delivered_revenue,
    COALESCE(r.processed_returns, 0) AS processed_returns,
    COALESCE(r.pending_returns, 0) AS pending_returns,
    COALESCE(s.delivered_revenue, 0) - COALESCE(r.processed_returns, 0) AS net_revenue,
    COALESCE(s.delivered_quantity, 0) AS delivered_quantity,
    COALESCE(s.delivered_orders, 0) AS delivered_orders,
    COALESCE(s.active_customers, 0) AS active_customers,
    t.target_revenue,
    t.target_quantity,
    t.target_revenue_initial,
    COALESCE(s.delivered_revenue, 0) - COALESCE(r.processed_returns, 0) - t.target_revenue AS revenue_gap,
    ROUND(100.0 * (COALESCE(s.delivered_revenue, 0) - COALESCE(r.processed_returns, 0))
          / NULLIF(t.target_revenue, 0), 2) AS achievement_pct
FROM grain AS g
LEFT JOIN sales AS s USING (employee_id, month_start_date)
LEFT JOIN returns AS r USING (employee_id, month_start_date)
LEFT JOIN targets AS t USING (employee_id, month_start_date)
LEFT JOIN month_version AS mv USING (month_start_date)
LEFT JOIN dwh.dim_employees AS e
  ON e.employee_id = g.employee_id
 AND g.month_start_date BETWEEN e.effective_from AND e.effective_to
ORDER BY g.month_start_date, g.employee_id;

ALTER TABLE dwh.mart_sales_vs_target ADD PRIMARY KEY (employee_id, month_start_date);
