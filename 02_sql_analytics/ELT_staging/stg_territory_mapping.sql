-- SRC08 · Phân công khách hàng cho nhân viên → staging.stg_territory_mapping
-- Grain: 1 bản ghi phân công (khóa territory_id); mỗi khách chỉ có 1 nhân viên phụ trách (có test riêng).

DROP TABLE IF EXISTS staging.stg_territory_mapping;

CREATE TABLE staging.stg_territory_mapping AS
-- Chuẩn hóa chuỗi rỗng và ép kiểu; chỉ đọc batch SUCCESS mới nhất.
SELECT
    NULLIF(BTRIM(territory_id), '') AS territory_id,
    NULLIF(BTRIM(employee_id), '') AS employee_id,
    NULLIF(BTRIM(customer_id), '') AS customer_id,
    NULLIF(BTRIM(region), '') AS region,
    NULLIF(BTRIM(team), '') AS team,
    NULLIF(BTRIM(effective_date), '')::date AS effective_date,
    NULLIF(BTRIM(expiry_date), '')::date AS expiry_date,
    NULLIF(BTRIM(version), '') AS version,
    _batch_id
FROM raw.territory_mapping
WHERE _batch_id = (
    SELECT batch_id FROM staging.v_latest_batch WHERE raw_table = 'territory_mapping'
);
