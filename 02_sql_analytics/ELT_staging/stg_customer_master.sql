-- SRC03 · Danh mục khách hàng → staging.stg_customer_master
-- Grain: 1 khách hàng (khóa customer_id). tax_code rỗng ở khoảng một nửa số dòng → NULL.

DROP TABLE IF EXISTS staging.stg_customer_master;

CREATE TABLE staging.stg_customer_master AS
-- Chuẩn hóa chuỗi rỗng và ép kiểu; chỉ đọc batch SUCCESS mới nhất.
SELECT
    NULLIF(BTRIM(customer_id), '') AS customer_id,
    NULLIF(BTRIM(customer_name), '') AS customer_name,
    NULLIF(BTRIM(customer_type), '') AS customer_type,
    NULLIF(BTRIM(channel), '') AS channel,
    NULLIF(BTRIM(province), '') AS province,
    NULLIF(BTRIM(region), '') AS region,
    NULLIF(BTRIM(address), '') AS address,
    NULLIF(BTRIM(phone), '') AS phone,
    NULLIF(BTRIM(tax_code), '') AS tax_code,
    NULLIF(BTRIM(join_date), '')::date AS join_date,
    NULLIF(BTRIM(credit_limit), '')::numeric AS credit_limit,
    NULLIF(BTRIM(status), '') AS status,
    _batch_id
FROM raw.customer_master
WHERE _batch_id = (
    SELECT batch_id FROM staging.v_latest_batch WHERE raw_table = 'customer_master'
);
