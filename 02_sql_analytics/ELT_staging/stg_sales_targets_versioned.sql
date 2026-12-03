-- SRC02 · Chỉ tiêu doanh số → staging.stg_sales_targets_versioned
-- Grain: nhân viên × năm × tháng × phiên bản (khóa employee_id, year, month, plan_version).
-- Giữ mọi phiên bản (v1, v2, …); việc chọn phiên bản áp dụng làm ở Gold (dwh.fact_targets).

DROP TABLE IF EXISTS staging.stg_sales_targets_versioned;

CREATE TABLE staging.stg_sales_targets_versioned AS
-- Chuẩn hóa chuỗi rỗng và ép kiểu; chỉ đọc batch SUCCESS mới nhất.
SELECT
    -- Thông tin phiên bản.
    NULLIF(BTRIM(plan_version), '') AS plan_version,
    NULLIF(BTRIM(version_date), '')::date AS version_date,
    NULLIF(BTRIM(effective_from), '')::date AS effective_from,
    NULLIF(BTRIM(effective_to), '')::date AS effective_to,
    -- Thông tin nhân viên tại thời điểm lập kế hoạch.
    NULLIF(BTRIM(employee_id), '') AS employee_id,
    NULLIF(BTRIM(employee_name), '') AS employee_name,
    NULLIF(BTRIM(region), '') AS region,
    NULLIF(BTRIM(team), '') AS team,
    -- Kỳ target.
    NULLIF(BTRIM(year), '')::integer AS year,
    NULLIF(BTRIM(month), '')::integer AS month,
    -- Các chỉ tiêu.
    NULLIF(BTRIM(target_revenue), '')::numeric AS target_revenue,
    NULLIF(BTRIM(target_quantity), '')::numeric AS target_quantity,
    NULLIF(BTRIM(target_new_customers), '')::numeric AS target_new_customers,
    _source_sheet,
    _batch_id
FROM raw.sales_target_plan
WHERE _batch_id = (
    SELECT batch_id FROM staging.v_latest_batch WHERE raw_table = 'sales_target_plan'
);
