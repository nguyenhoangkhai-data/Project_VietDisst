-- SRC01 · Giao dịch bán hàng trực tiếp → staging.stg_sales_transactions
-- Grain: 1 sản phẩm trong 1 đơn (khóa order_id + product_id).
-- Kiểm tra chất lượng: tests/silver_tests.sql.

DROP TABLE IF EXISTS staging.stg_sales_transactions;

CREATE TABLE staging.stg_sales_transactions AS
-- Chuẩn hóa chuỗi rỗng và ép kiểu; chỉ đọc batch SUCCESS mới nhất.
SELECT
    NULLIF(BTRIM(order_id), '') AS order_id,
    NULLIF(BTRIM(order_date), '')::date AS order_date,
    NULLIF(BTRIM(order_month), '')::integer AS order_month,
    NULLIF(BTRIM(order_quarter), '')::integer AS order_quarter,
    NULLIF(BTRIM(order_year), '')::integer AS order_year,
    NULLIF(BTRIM(customer_id), '') AS customer_id,
    NULLIF(BTRIM(region), '') AS region,
    NULLIF(BTRIM(province), '') AS province,
    NULLIF(BTRIM(channel), '') AS channel,
    NULLIF(BTRIM(employee_id), '') AS employee_id,
    NULLIF(BTRIM(product_id), '') AS product_id,
    NULLIF(BTRIM(product_category), '') AS product_category,
    NULLIF(BTRIM(quantity), '')::numeric AS quantity,
    NULLIF(BTRIM(unit_price), '')::numeric AS unit_price,
    NULLIF(BTRIM(discount_pct), '')::numeric AS discount_pct,
    NULLIF(BTRIM(discount_amount), '')::numeric AS discount_amount,
    NULLIF(BTRIM(gross_amount), '')::numeric AS gross_amount,
    NULLIF(BTRIM(net_amount), '')::numeric AS net_amount,
    NULLIF(BTRIM(delivery_status), '') AS delivery_status,
    NULLIF(BTRIM(payment_method), '') AS payment_method,
    NULLIF(BTRIM(payment_status), '') AS payment_status,
    _batch_id
FROM raw.sales_transactions
WHERE _batch_id = (
    SELECT batch_id FROM staging.v_latest_batch WHERE raw_table = 'sales_transactions'
);
