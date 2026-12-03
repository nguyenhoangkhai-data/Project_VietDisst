-- fact_distributor_orders · Đơn hàng phân phối (Branch B). Grain: 1 sản phẩm trong 1 đơn NPP.
--
-- Quy tắc (chi tiết ở docs/04_kpi_definitions.md):
--   * Đúng hẹn = ngày giao thực tế ≤ ngày hẹn giao, tự so sánh ngày (không dùng cờ ontime_delivery
--     của nguồn vì 168 dòng ghi lệch với ngày thực tế).
--   * Dòng Cancelled bị loại khỏi fill rate: nguồn vẫn ghi qty_delivered cho cả 1.740 dòng hủy.
--   * qty_delivered_ontime = số lượng giao của dòng đúng hẹn → tử số của Fill rate đúng hạn (BRD).

DROP TABLE IF EXISTS dwh.fact_distributor_orders CASCADE;

CREATE TABLE dwh.fact_distributor_orders (
    distributor_order_key bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_id text NOT NULL,
    product_id text NOT NULL,
    order_date date NOT NULL,
    date_key integer NOT NULL REFERENCES dwh.dim_date (date_key),
    distributor_key bigint NOT NULL REFERENCES dwh.dim_distributors (distributor_key),
    product_key bigint NOT NULL REFERENCES dwh.dim_products (product_key),
    order_region text,
    order_channel text,
    product_category text,
    qty_ordered numeric,
    qty_delivered numeric,
    qty_delivered_ontime numeric,       -- số lượng giao đúng hẹn (0 nếu trễ hoặc hủy)
    unit_price_list numeric,            -- giá niêm yết
    distributor_price numeric,          -- giá bán cho NPP (dùng tính giá trị)
    ordered_amount numeric,             -- giá trị đặt = qty_ordered × distributor_price
    delivered_amount numeric,           -- giá trị giao = qty_delivered × distributor_price
    expected_delivery_date date,
    actual_delivery_date date,
    promised_days integer,              -- số ngày hẹn giao (nguồn: luôn 2 ngày)
    lead_time_days integer,             -- số ngày giao thực tế
    delivery_status text,
    is_cancelled boolean NOT NULL,
    is_ontime boolean,                  -- NULL với dòng Cancelled
    payment_terms text,
    payment_terms_days integer,
    is_promo_period boolean NOT NULL,
    UNIQUE (order_id, product_id)
);

INSERT INTO dwh.fact_distributor_orders (
    order_id, product_id, order_date, date_key, distributor_key, product_key,
    order_region, order_channel, product_category, qty_ordered, qty_delivered, qty_delivered_ontime,
    unit_price_list, distributor_price, ordered_amount, delivered_amount,
    expected_delivery_date, actual_delivery_date, promised_days, lead_time_days,
    delivery_status, is_cancelled, is_ontime,
    payment_terms, payment_terms_days, is_promo_period
)
WITH lines AS (
    SELECT
        o.*,
        o.delivery_status = 'Cancelled' AS cancelled,
        CASE WHEN o.delivery_status <> 'Cancelled'
             THEN o.actual_delivery_date <= o.expected_delivery_date END AS ontime
    FROM staging.stg_distributor_orders AS o
)
SELECT
    l.order_id,
    l.product_id,
    l.order_date,
    d.date_key,
    COALESCE(dd.distributor_key, -1) AS distributor_key,
    COALESCE(p.product_key, -1) AS product_key,
    l.region AS order_region,
    l.channel AS order_channel,
    l.product_category,
    l.qty_ordered,
    l.qty_delivered,
    CASE WHEN l.ontime THEN l.qty_delivered ELSE 0 END AS qty_delivered_ontime,
    l.unit_price_list,
    l.distributor_price,
    l.gross_amount AS ordered_amount,
    l.delivered_amount,
    l.expected_delivery_date,
    l.actual_delivery_date,
    l.expected_delivery_date - l.order_date AS promised_days,
    l.actual_delivery_date - l.order_date AS lead_time_days,
    l.delivery_status,
    l.cancelled AS is_cancelled,
    l.ontime AS is_ontime,
    l.payment_terms,
    l.payment_terms_days,
    EXISTS (
        SELECT 1
        FROM dwh.bridge_promotion_product AS b
        JOIN dwh.dim_promotions AS pr USING (promotion_key)
        WHERE b.product_id = l.product_id
          AND l.order_date BETWEEN pr.start_date AND pr.end_date
          AND pr.target_channel IN ('All', l.channel)
          AND pr.target_region IN ('All', l.region)
    ) AS is_promo_period
FROM lines AS l
LEFT JOIN dwh.dim_date AS d ON d.full_date = l.order_date
LEFT JOIN dwh.dim_distributors AS dd
  ON dd.distributor_id = l.distributor_id
 AND l.order_date BETWEEN dd.effective_from AND dd.effective_to
LEFT JOIN dwh.dim_products AS p ON p.product_id = l.product_id
ORDER BY l.order_date, l.order_id, l.product_id;
