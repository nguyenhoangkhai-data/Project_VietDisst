-- SRC07 · Nhân viên (sheet v1 đầu năm + sheet v2 điều chỉnh) → staging.stg_employee_master
-- Grain: 1 nhân viên × 1 phiên bản danh sách (khóa employee_id + version).
-- v1 hiệu lực 01/01/2024, v2 hiệu lực 01/07/2024. Lịch sử SCD2 dựng ở dwh.dim_employees.

DROP TABLE IF EXISTS staging.stg_employee_master;

CREATE TABLE staging.stg_employee_master AS
-- Chuẩn hóa chuỗi rỗng và ép kiểu; chỉ đọc batch SUCCESS mới nhất.
SELECT
    NULLIF(BTRIM(employee_id), '') AS employee_id,
    NULLIF(BTRIM(full_name), '') AS full_name,
    NULLIF(BTRIM(gender), '') AS gender,
    NULLIF(BTRIM(date_of_birth), '')::date AS date_of_birth,
    NULLIF(BTRIM(join_date), '')::date AS join_date,
    NULLIF(BTRIM("position"), '') AS "position",
    NULLIF(BTRIM(region), '') AS region,
    NULLIF(BTRIM(team), '') AS team,
    NULLIF(BTRIM(email), '') AS email,
    NULLIF(BTRIM(phone), '') AS phone,
    NULLIF(BTRIM(status), '') AS status,
    NULLIF(BTRIM(version), '') AS version,
    NULLIF(BTRIM(effective_date), '')::date AS effective_date,
    NULLIF(BTRIM(resign_date), '')::date AS resign_date,
    NULLIF(BTRIM(transfer_note), '') AS transfer_note,
    _source_sheet,
    _batch_id
FROM raw.employee_master
WHERE _batch_id = (
    SELECT batch_id FROM staging.v_latest_batch WHERE raw_table = 'employee_master'
);
