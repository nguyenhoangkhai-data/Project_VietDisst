-- Tách applicable_products của SRC10, ra staging.stg_promotion_products
-- Grain: 1 chương trình x 1 sản phẩm (khóa promotion_id + product_id).
-- Ví dụ: "PRD0017|PRD0040" thành 2 dòng. Chạy sau stg_promotion_program.sql.

DROP TABLE IF EXISTS staging.stg_promotion_products;

CREATE TABLE staging.stg_promotion_products AS
SELECT DISTINCT
    p.promotion_id,
    BTRIM(x.product_id) AS product_id
FROM staging.stg_promotion_program AS p
CROSS JOIN LATERAL unnest(string_to_array(p.applicable_products, '|')) AS x(product_id)
WHERE NULLIF(BTRIM(x.product_id), '') IS NOT NULL;
