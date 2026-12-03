-- fact_targets: chỉ tiêu doanh số. Grain: nhân viên x tháng x phiên bản kế hoạch.
DROP TABLE IF EXISTS dwh.fact_targets CASCADE;

CREATE TABLE dwh.fact_targets (
    target_key bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    employee_id text NOT NULL,
    year integer NOT NULL,
    month integer NOT NULL CHECK (month BETWEEN 1 AND 12),
    plan_version text NOT NULL,
    version_number integer NOT NULL,    -- v2 thành 2, dùng để sắp xếp
    month_start_date date NOT NULL,
    date_key integer NOT NULL REFERENCES dwh.dim_date (date_key),
    employee_key bigint NOT NULL REFERENCES dwh.dim_employees (employee_key),
    version_date date NOT NULL,
    effective_from date NOT NULL,
    effective_to date NOT NULL CHECK (effective_to >= effective_from),
    plan_region text,                   -- vùng/nhóm ghi trong file kế hoạch
    plan_team text,
    target_revenue numeric,
    target_quantity numeric,
    target_new_customers numeric,
    is_latest boolean NOT NULL,
    is_effective boolean NOT NULL,
    UNIQUE (employee_id, year, month, plan_version)
);

INSERT INTO dwh.fact_targets (
    employee_id, year, month, plan_version, version_number, month_start_date, date_key, employee_key,
    version_date, effective_from, effective_to, plan_region, plan_team,
    target_revenue, target_quantity, target_new_customers, is_latest, is_effective
)
WITH
targets AS (
    SELECT t.*, MAKE_DATE(t.year, t.month, 1) AS month_start_date
    FROM staging.stg_sales_targets_versioned AS t
),
chosen_version AS ( -- phiên bản áp dụng cho từng tháng (cả công ty)
    SELECT DISTINCT ON (month_start_date)
        month_start_date, plan_version
    FROM targets
    WHERE month_start_date BETWEEN effective_from AND effective_to
    ORDER BY month_start_date, version_date DESC, plan_version DESC
),
latest_version AS ( -- phiên bản mới nhất của từng nhân viên x tháng
    SELECT DISTINCT ON (employee_id, month_start_date)
        employee_id, month_start_date, plan_version
    FROM targets
    ORDER BY employee_id, month_start_date, version_date DESC, plan_version DESC
)
SELECT
    t.employee_id,
    t.year,
    t.month,
    t.plan_version,
    SUBSTRING(t.plan_version FROM '[0-9]+')::integer AS version_number,
    t.month_start_date,
    d.date_key,
    COALESCE(e.employee_key, -1) AS employee_key,
    t.version_date,
    t.effective_from,
    t.effective_to,
    t.region AS plan_region,
    t.team AS plan_team,
    t.target_revenue,
    t.target_quantity,
    t.target_new_customers,
    l.plan_version IS NOT NULL AS is_latest,
    v.plan_version IS NOT NULL AS is_effective
FROM targets AS t
LEFT JOIN dwh.dim_date AS d ON d.full_date = t.month_start_date
LEFT JOIN dwh.dim_employees AS e
  ON e.employee_id = t.employee_id
 AND t.month_start_date BETWEEN e.effective_from AND e.effective_to
LEFT JOIN latest_version AS l
  ON l.employee_id = t.employee_id
 AND l.month_start_date = t.month_start_date
 AND l.plan_version = t.plan_version
LEFT JOIN chosen_version AS v
  ON v.month_start_date = t.month_start_date
 AND v.plan_version = t.plan_version
ORDER BY t.month_start_date, t.employee_id, t.plan_version;
