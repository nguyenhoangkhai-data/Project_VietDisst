-- Point-in-time (BRD 5.3): xem lại kế hoạch và cơ cấu nhân viên tại một ngày bất kỳ.
-- Lịch sử đã nằm đủ trong fact_targets (ngày ban hành, hiệu lực) và dim_employees (SCD2),
-- nên chỉ cần hàm đọc lại, không cần bảng snapshot.
--
-- Cách dùng:
--   SELECT plan_version, SUM(target_revenue) FROM dwh.fn_targets_as_of('2024-06-30') GROUP BY 1;
--   SELECT region, COUNT(*) FROM dwh.fn_employees_as_of('2024-03-01') GROUP BY 1;

-- 1. Kế hoạch đang áp dụng vào một ngày: mỗi tháng lấy phiên bản ban hành mới nhất tính đến ngày hỏi
--    và có hiệu lực cho tháng đó (cùng quy tắc với cờ is_effective của fact_targets).
CREATE OR REPLACE FUNCTION dwh.fn_targets_as_of(p_as_of date)
RETURNS TABLE (employee_id text, month_start_date date, plan_version text, version_number integer,
               version_date date, target_revenue numeric)
LANGUAGE sql STABLE
BEGIN ATOMIC
    WITH chosen AS (
        SELECT DISTINCT ON (f.month_start_date) f.month_start_date, f.plan_version
        FROM dwh.fact_targets AS f
        WHERE f.version_date <= p_as_of
          AND f.month_start_date BETWEEN f.effective_from AND f.effective_to
        ORDER BY f.month_start_date, f.version_date DESC, f.plan_version DESC
    )
    SELECT t.employee_id, t.month_start_date, t.plan_version, t.version_number,
           t.version_date, t.target_revenue
    FROM dwh.fact_targets AS t
    JOIN chosen AS c ON c.month_start_date = t.month_start_date AND c.plan_version = t.plan_version;
END;

-- 2. Vùng, nhóm, chức danh của nhân viên vào một ngày (đọc lịch sử SCD2, bỏ dòng Unknown).
CREATE OR REPLACE FUNCTION dwh.fn_employees_as_of(p_as_of date)
RETURNS TABLE (employee_key bigint, employee_id text, full_name text, "position" text, region text,
               team text, status text, effective_from date, effective_to date)
LANGUAGE sql STABLE
BEGIN ATOMIC
    SELECT e.employee_key, e.employee_id, e.full_name, e."position", e.region, e.team, e.status,
           e.effective_from, e.effective_to
    FROM dwh.dim_employees AS e
    WHERE e.employee_key > 0
      AND p_as_of BETWEEN e.effective_from AND e.effective_to;
END;
