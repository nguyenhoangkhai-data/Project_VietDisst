-- SRC04 · Danh mục sản phẩm → staging.stg_product_master
-- Grain: 1 sản phẩm (khóa product_id). Chỉ nạp sheet Products; sheet Category_Summary là bảng tổng hợp nên loader bỏ qua.

DROP TABLE IF EXISTS staging.stg_product_master;

CREATE TABLE staging.stg_product_master AS
-- Chuẩn hóa chuỗi rỗng và ép kiểu; chỉ đọc batch SUCCESS mới nhất.
SELECT
    NULLIF(BTRIM(product_id), '') AS product_id,
    NULLIF(BTRIM(product_name), '') AS product_name,
    NULLIF(BTRIM(category), '') AS category,
    NULLIF(BTRIM(sub_category), '') AS sub_category,
    NULLIF(BTRIM(unit), '') AS unit,
    NULLIF(BTRIM(unit_price), '')::numeric AS unit_price,
    NULLIF(BTRIM(cost_price), '')::numeric AS cost_price,
    NULLIF(BTRIM(weight_gram), '')::numeric AS weight_gram,
    NULLIF(BTRIM(status), '') AS status,
    NULLIF(BTRIM(launch_date), '')::date AS launch_date,
    _batch_id
FROM raw.product_master
WHERE _batch_id = (
    SELECT batch_id FROM staging.v_latest_batch WHERE raw_table = 'product_master'
);
