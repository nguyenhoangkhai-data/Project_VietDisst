-- SRC09 · Phiếu trả hàng → staging.stg_return_transactions
-- Grain: 1 phiếu trả (khóa return_id); nối về dòng bán gốc qua original_order_id + product_id.

DROP TABLE IF EXISTS staging.stg_return_transactions;

CREATE TABLE staging.stg_return_transactions AS
-- Chuẩn hóa chuỗi rỗng và ép kiểu; chỉ đọc batch SUCCESS mới nhất.
SELECT
    NULLIF(BTRIM(return_id), '') AS return_id,
    NULLIF(BTRIM(original_order_id), '') AS original_order_id,
    NULLIF(BTRIM(return_date), '')::date AS return_date,
    NULLIF(BTRIM(return_month), '')::integer AS return_month,
    NULLIF(BTRIM(customer_id), '') AS customer_id,
    NULLIF(BTRIM(employee_id), '') AS employee_id,
    NULLIF(BTRIM(product_id), '') AS product_id,
    NULLIF(BTRIM(region), '') AS region,
    NULLIF(BTRIM(province), '') AS province,
    NULLIF(BTRIM(return_quantity), '')::numeric AS return_quantity,
    NULLIF(BTRIM(unit_price), '')::numeric AS unit_price,
    NULLIF(BTRIM(return_amount), '')::numeric AS return_amount,
    NULLIF(BTRIM(return_reason), '') AS return_reason,
    NULLIF(BTRIM(status), '') AS status,
    _batch_id
FROM raw.return_transactions
WHERE _batch_id = (
    SELECT batch_id FROM staging.v_latest_batch WHERE raw_table = 'return_transactions'
);
