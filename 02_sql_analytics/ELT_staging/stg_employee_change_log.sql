-- SRC07 · Sheet Change_Log → staging.stg_employee_change_log
-- Grain: 1 thay đổi của 1 nhân viên (khóa employee_id + effective_date).
-- Dùng để đối chiếu với chênh lệch v1–v2 khi dựng SCD2 (test br_employee_changes_match_change_log).

DROP TABLE IF EXISTS staging.stg_employee_change_log;

CREATE TABLE staging.stg_employee_change_log AS
-- Chuẩn hóa chuỗi rỗng và ép kiểu; chỉ đọc batch SUCCESS mới nhất.
SELECT
    NULLIF(BTRIM(employee_id), '') AS employee_id,
    NULLIF(BTRIM(employee_name), '') AS employee_name,
    NULLIF(BTRIM(change_type), '') AS change_type,
    NULLIF(BTRIM(effective_date), '')::date AS effective_date,
    NULLIF(BTRIM(old_region), '') AS old_region,
    NULLIF(BTRIM(new_region), '') AS new_region,
    NULLIF(BTRIM(old_team), '') AS old_team,
    NULLIF(BTRIM(new_team), '') AS new_team,
    _batch_id
FROM raw.employee_change_log
WHERE _batch_id = (
    SELECT batch_id FROM staging.v_latest_batch WHERE raw_table = 'employee_change_log'
);
