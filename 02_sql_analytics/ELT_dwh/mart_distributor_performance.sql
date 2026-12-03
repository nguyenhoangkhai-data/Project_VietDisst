-- mart_distributor_performance · Hiệu suất nhà phân phối. Grain: NPP × tháng.
-- Nguồn: dwh.fact_distributor_orders.
-- Các tỷ lệ trong mart dùng để xem nhanh; khi gộp nhiều tháng hoặc nhiều NPP phải tính lại
-- từ tử số và mẫu số (các cột qty_*, *_lines), không cộng hay lấy trung bình các tỷ lệ.

DROP TABLE IF EXISTS dwh.mart_distributor_performance CASCADE;

CREATE TABLE dwh.mart_distributor_performance AS
WITH
lines AS (
    SELECT f.*, d.month_start_date
    FROM dwh.fact_distributor_orders AS f
    JOIN dwh.dim_date AS d USING (date_key)
),
order_dates AS ( -- khoảng cách giữa hai lần đặt hàng liên tiếp của mỗi NPP
    SELECT distributor_key, order_date,
           order_date - LAG(order_date) OVER (PARTITION BY distributor_key ORDER BY order_date) AS gap_days
    FROM (SELECT DISTINCT distributor_key, order_date FROM lines) AS x
),
gaps AS (
    SELECT distributor_key, DATE_TRUNC('month', order_date)::date AS month_start_date,
           MAX(gap_days) AS max_gap_days
    FROM order_dates
    GROUP BY distributor_key, DATE_TRUNC('month', order_date)::date
),
monthly AS (
    SELECT
        distributor_key,
        month_start_date,
        COUNT(DISTINCT order_id) AS total_orders,
        COUNT(*) AS total_lines,
        COUNT(*) FILTER (WHERE is_cancelled) AS cancelled_lines,
        COUNT(*) FILTER (WHERE NOT is_cancelled) AS valid_lines,
        COUNT(*) FILTER (WHERE is_ontime) AS ontime_lines,
        SUM(qty_ordered) FILTER (WHERE NOT is_cancelled) AS qty_ordered,
        SUM(qty_delivered) FILTER (WHERE NOT is_cancelled) AS qty_delivered,
        SUM(qty_delivered_ontime) AS qty_delivered_ontime,
        SUM(ordered_amount) AS ordered_amount_all,
        SUM(ordered_amount) FILTER (WHERE NOT is_cancelled) AS ordered_amount,
        SUM(delivered_amount) FILTER (WHERE NOT is_cancelled) AS delivered_amount,
        ROUND(AVG(lead_time_days) FILTER (WHERE NOT is_cancelled), 2) AS avg_lead_time_days,
        MIN(order_date) AS first_order_date,
        MAX(order_date) AS last_order_date
    FROM lines
    GROUP BY distributor_key, month_start_date
)
SELECT
    m.distributor_key,
    dd.distributor_id,
    dd.distributor_name,
    dd.tier,
    dd.channel,
    dd.region,
    dd.assigned_supervisor_id,
    m.month_start_date,
    m.total_orders,
    m.total_lines,
    m.cancelled_lines,
    m.valid_lines,
    m.ontime_lines,
    m.qty_ordered,
    m.qty_delivered,
    m.qty_delivered_ontime,
    m.ordered_amount_all,
    m.ordered_amount,
    m.delivered_amount,
    m.avg_lead_time_days,
    m.first_order_date,
    m.last_order_date,
    g.max_gap_days,
    COALESCE(g.max_gap_days > 30, FALSE) AS had_gap_over_30_days,
    ROUND(100.0 * m.qty_delivered / NULLIF(m.qty_ordered, 0), 2) AS fill_rate_qty_pct,
    ROUND(100.0 * m.ontime_lines / NULLIF(m.valid_lines, 0), 2) AS ontime_line_pct,
    ROUND(100.0 * m.qty_delivered_ontime / NULLIF(m.qty_ordered, 0), 2) AS ontime_fill_rate_pct
FROM monthly AS m
JOIN dwh.dim_distributors AS dd USING (distributor_key)
LEFT JOIN gaps AS g USING (distributor_key, month_start_date)
ORDER BY m.month_start_date, dd.distributor_id;

ALTER TABLE dwh.mart_distributor_performance ADD PRIMARY KEY (distributor_key, month_start_date);
