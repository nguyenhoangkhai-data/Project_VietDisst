-- SRC10 · Chương trình khuyến mãi → staging.stg_promotion_program
-- Grain: 1 chương trình (khóa promotion_id). applicable_products có dạng "PRD0017|PRD0040",
-- được tách thành từng dòng ở stg_promotion_products.sql.

DROP TABLE IF EXISTS staging.stg_promotion_program;

CREATE TABLE staging.stg_promotion_program AS
-- Chuẩn hóa chuỗi rỗng và ép kiểu; chỉ đọc batch SUCCESS mới nhất.
SELECT
    NULLIF(BTRIM(promotion_id), '') AS promotion_id,
    NULLIF(BTRIM(promotion_name), '') AS promotion_name,
    NULLIF(BTRIM(promotion_type), '') AS promotion_type,
    NULLIF(BTRIM(target_channel), '') AS target_channel,
    NULLIF(BTRIM(target_region), '') AS target_region,
    NULLIF(BTRIM(start_date), '')::date AS start_date,
    NULLIF(BTRIM(end_date), '')::date AS end_date,
    NULLIF(BTRIM(applicable_products), '') AS applicable_products,
    NULLIF(BTRIM(discount_pct), '')::numeric AS discount_pct,
    NULLIF(BTRIM(min_order_quantity), '')::numeric AS min_order_quantity,
    NULLIF(BTRIM(budget_vnd), '')::numeric AS budget_vnd,
    NULLIF(BTRIM(actual_cost_vnd), '')::numeric AS actual_cost_vnd,
    NULLIF(BTRIM(status), '') AS status,
    NULLIF(BTRIM(created_by), '') AS created_by,
    _batch_id
FROM raw.promotion_program
WHERE _batch_id = (
    SELECT batch_id FROM staging.v_latest_batch WHERE raw_table = 'promotion_program'
);
