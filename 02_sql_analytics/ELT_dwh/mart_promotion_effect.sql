-- mart_promotion_effect · Hiệu quả sơ bộ của khuyến mãi. Grain: chương trình × kênh bán (trực tiếp / phân phối).
--
-- Cách so sánh (ước lượng sơ bộ, không phải đo nhân quả):
--   trong kỳ  = doanh số các sản phẩm áp dụng, đúng kênh và vùng mục tiêu, từ start_date đến end_date
--   trước kỳ  = cùng nhóm sản phẩm/kênh/vùng, khoảng ngày dài bằng chương trình ngay trước start_date
--   uplift    = (doanh số trung bình/ngày trong kỳ − trước kỳ) ÷ trước kỳ
--   doanh số tăng thêm = (TB/ngày trong kỳ − TB/ngày trước kỳ) × số ngày chương trình
--   ROI sơ bộ (tính ở Power BI) = doanh số tăng thêm ÷ chi phí thực tế (dim_promotions.actual_cost_vnd)
-- Hạn chế: chương trình bắt đầu đầu tháng 1 không có đủ dữ liệu trước kỳ (dữ liệu bắt đầu 01/01/2024)
-- → is_comparable = FALSE; mốc trước kỳ có thể lệch vì mùa vụ (Tết, cuối năm); nhiều chương trình chồng nhau.

DROP TABLE IF EXISTS dwh.mart_promotion_effect CASCADE;

CREATE TABLE dwh.mart_promotion_effect AS
WITH
data_start AS (
    SELECT MIN(full_date) AS start_date
    FROM dwh.dim_date AS d
    WHERE EXISTS (SELECT 1 FROM dwh.fact_sales AS f WHERE f.date_key = d.date_key)
),
windows AS (
    SELECT
        p.promotion_key, p.promotion_id, p.target_channel, p.target_region,
        p.start_date, p.end_date, p.duration_days,
        p.start_date - p.duration_days AS pre_start,
        p.start_date - 1 AS pre_end,
        GREATEST(p.start_date - p.duration_days, ds.start_date) AS pre_start_observed
    FROM dwh.dim_promotions AS p
    CROSS JOIN data_start AS ds
),
direct AS ( -- bán trực tiếp: doanh thu dòng Delivered
    SELECT w.promotion_key,
           SUM(f.net_amount) FILTER (WHERE f.order_date BETWEEN w.start_date AND w.end_date) AS revenue_during,
           SUM(f.net_amount) FILTER (WHERE f.order_date BETWEEN w.pre_start AND w.pre_end) AS revenue_before
    FROM windows AS w
    JOIN dwh.bridge_promotion_product AS b USING (promotion_key)
    JOIN dwh.fact_sales AS f
      ON f.product_key = b.product_key
     AND f.is_delivered
     AND f.order_date BETWEEN w.pre_start AND w.end_date
     AND w.target_channel IN ('All', f.sales_channel)
     AND w.target_region IN ('All', f.sales_region)
    GROUP BY w.promotion_key
),
distribution AS ( -- phân phối: giá trị giao của dòng không hủy
    SELECT w.promotion_key,
           SUM(f.delivered_amount) FILTER (WHERE f.order_date BETWEEN w.start_date AND w.end_date) AS revenue_during,
           SUM(f.delivered_amount) FILTER (WHERE f.order_date BETWEEN w.pre_start AND w.pre_end) AS revenue_before
    FROM windows AS w
    JOIN dwh.bridge_promotion_product AS b USING (promotion_key)
    JOIN dwh.fact_distributor_orders AS f
      ON f.product_key = b.product_key
     AND NOT f.is_cancelled
     AND f.order_date BETWEEN w.pre_start AND w.end_date
     AND w.target_channel IN ('All', f.order_channel)
     AND w.target_region IN ('All', f.order_region)
    GROUP BY w.promotion_key
),
combined AS (
    SELECT w.*, 'Bán trực tiếp'::text AS channel_group,
           COALESCE(x.revenue_during, 0) AS revenue_during, COALESCE(x.revenue_before, 0) AS revenue_before
    FROM windows AS w LEFT JOIN direct AS x USING (promotion_key)
    UNION ALL
    SELECT w.*, 'Phân phối'::text,
           COALESCE(x.revenue_during, 0), COALESCE(x.revenue_before, 0)
    FROM windows AS w LEFT JOIN distribution AS x USING (promotion_key)
),
rates AS (
    SELECT c.*,
           c.pre_end - c.pre_start_observed + 1 AS days_before_observed,
           c.revenue_during / c.duration_days AS avg_daily_during,
           c.revenue_before / NULLIF(c.pre_end - c.pre_start_observed + 1, 0) AS avg_daily_before
    FROM combined AS c
)
SELECT
    promotion_key,
    promotion_id,
    channel_group,
    start_date,
    end_date,
    duration_days,
    pre_start,
    pre_end,
    days_before_observed,
    (days_before_observed >= 0.5 * duration_days) AS is_comparable,
    ROUND(revenue_during, 0) AS revenue_during,
    ROUND(revenue_before, 0) AS revenue_before,
    ROUND(avg_daily_during, 0) AS avg_daily_during,
    ROUND(avg_daily_before, 0) AS avg_daily_before,
    ROUND(100.0 * (avg_daily_during - avg_daily_before) / NULLIF(avg_daily_before, 0), 2) AS uplift_pct,
    ROUND((avg_daily_during - avg_daily_before) * duration_days, 0) AS incremental_revenue
FROM rates
ORDER BY promotion_id, channel_group;

ALTER TABLE dwh.mart_promotion_effect ADD PRIMARY KEY (promotion_key, channel_group);
