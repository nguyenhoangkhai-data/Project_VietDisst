-- SRC05 · Đơn hàng nhà phân phối → staging.stg_distributor_orders
-- Grain: 1 sản phẩm trong 1 đơn phân phối (khóa order_id + product_id).
-- Hai cột đổi giá trị bằng CASE: ontime_delivery Yes/No → TRUE/FALSE;
-- payment_terms COD → 0, NETxx → xx ngày (nguồn có NET15, NET30, NET45).

DROP TABLE IF EXISTS staging.stg_distributor_orders;

CREATE TABLE staging.stg_distributor_orders AS
-- Chuẩn hóa chuỗi rỗng và ép kiểu; chỉ đọc batch SUCCESS mới nhất.
SELECT
    NULLIF(BTRIM(order_id), '') AS order_id,
    NULLIF(BTRIM(order_date), '')::date AS order_date,
    NULLIF(BTRIM(order_month), '')::integer AS order_month,
    NULLIF(BTRIM(order_quarter), '')::integer AS order_quarter,
    NULLIF(BTRIM(distributor_id), '') AS distributor_id,
    NULLIF(BTRIM(region), '') AS region,
    NULLIF(BTRIM(channel), '') AS channel,
    NULLIF(BTRIM(product_id), '') AS product_id,
    NULLIF(BTRIM(product_category), '') AS product_category,
    NULLIF(BTRIM(qty_ordered), '')::numeric AS qty_ordered,
    NULLIF(BTRIM(qty_delivered), '')::numeric AS qty_delivered,
    NULLIF(BTRIM(fill_rate_pct), '')::numeric AS fill_rate_pct,
    NULLIF(BTRIM(unit_price_list), '')::numeric AS unit_price_list,
    NULLIF(BTRIM(distributor_price), '')::numeric AS distributor_price,
    NULLIF(BTRIM(gross_amount), '')::numeric AS gross_amount,
    NULLIF(BTRIM(delivered_amount), '')::numeric AS delivered_amount,
    NULLIF(BTRIM(expected_delivery_date), '')::date AS expected_delivery_date,
    NULLIF(BTRIM(actual_delivery_date), '')::date AS actual_delivery_date,
    CASE LOWER(BTRIM(ontime_delivery)) WHEN 'yes' THEN TRUE WHEN 'no' THEN FALSE END AS ontime_delivery,
    NULLIF(BTRIM(delivery_status), '') AS delivery_status,
    NULLIF(BTRIM(payment_terms), '') AS payment_terms,
    CASE
        WHEN BTRIM(payment_terms) = 'COD' THEN 0
        WHEN BTRIM(payment_terms) ~ '^NET[0-9]+$' THEN SUBSTRING(BTRIM(payment_terms) FROM '[0-9]+')::integer
    END AS payment_terms_days,
    _batch_id
FROM raw.distributor_orders
WHERE _batch_id = (
    SELECT batch_id FROM staging.v_latest_batch WHERE raw_table = 'distributor_orders'
);
