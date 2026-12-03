-- SRC06 · Danh mục nhà phân phối → staging.stg_distributor_master
-- Grain: 1 nhà phân phối (khóa distributor_id). assigned_supervisor_id là Sales Supervisor quản lý NPP (dùng cho phân quyền).

DROP TABLE IF EXISTS staging.stg_distributor_master;

CREATE TABLE staging.stg_distributor_master AS
-- Chuẩn hóa chuỗi rỗng và ép kiểu; chỉ đọc batch SUCCESS mới nhất.
SELECT
    NULLIF(BTRIM(distributor_id), '') AS distributor_id,
    NULLIF(BTRIM(distributor_name), '') AS distributor_name,
    NULLIF(BTRIM(tier), '') AS tier,
    NULLIF(BTRIM(channel), '') AS channel,
    NULLIF(BTRIM(province), '') AS province,
    NULLIF(BTRIM(region), '') AS region,
    NULLIF(BTRIM(contact_person), '') AS contact_person,
    NULLIF(BTRIM(phone), '') AS phone,
    NULLIF(BTRIM(email), '') AS email,
    NULLIF(BTRIM(tax_code), '') AS tax_code,
    NULLIF(BTRIM(join_date), '')::date AS join_date,
    NULLIF(BTRIM(credit_limit), '')::numeric AS credit_limit,
    NULLIF(BTRIM(status), '') AS status,
    NULLIF(BTRIM(assigned_supervisor_id), '') AS assigned_supervisor_id,
    _batch_id
FROM raw.distributor_master
WHERE _batch_id = (
    SELECT batch_id FROM staging.v_latest_batch WHERE raw_table = 'distributor_master'
);
