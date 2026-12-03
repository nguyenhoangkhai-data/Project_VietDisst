-- dim_promotions · Chương trình khuyến mãi (SRC10), mỗi chương trình 1 dòng.
-- Danh sách sản phẩm áp dụng nằm ở bridge_promotion_product.
-- Lưu ý dữ liệu: 3 chương trình trạng thái Planned vẫn có chi phí thực tế và thời gian trong 2024;
-- project vẫn tính cả 40 chương trình (giả định trạng thái chưa được cập nhật), ghi trong docs/06_assumptions_log.md.

DROP TABLE IF EXISTS dwh.dim_promotions CASCADE;

CREATE TABLE dwh.dim_promotions AS
SELECT
    ROW_NUMBER() OVER (ORDER BY p.promotion_id) AS promotion_key,   -- khóa thay thế 1, 2, 3...
    p.promotion_id,
    p.promotion_name,
    p.promotion_id || ' · ' || p.promotion_name AS promotion_label,  -- PROMO001 · Tên chương trình
    p.promotion_type,
    p.target_channel,                                                -- All = mọi kênh
    p.target_region,                                                 -- All = toàn quốc
    p.start_date,
    p.end_date,
    p.end_date - p.start_date + 1 AS duration_days,
    p.discount_pct,
    p.min_order_quantity,
    p.budget_vnd,
    p.actual_cost_vnd,
    p.status,
    p.created_by
FROM staging.stg_promotion_program AS p;

ALTER TABLE dwh.dim_promotions
    ADD PRIMARY KEY (promotion_key),
    ADD UNIQUE (promotion_id),
    ALTER COLUMN promotion_id SET NOT NULL;
