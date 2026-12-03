-- bridge_promotion_product: chương trình x sản phẩm (kỳ vọng 145 dòng).
DROP TABLE IF EXISTS dwh.bridge_promotion_product CASCADE;

CREATE TABLE dwh.bridge_promotion_product (
    promotion_key bigint NOT NULL REFERENCES dwh.dim_promotions (promotion_key),
    product_key bigint NOT NULL REFERENCES dwh.dim_products (product_key),
    promotion_id text NOT NULL,
    product_id text NOT NULL,
    PRIMARY KEY (promotion_key, product_key)
);

INSERT INTO dwh.bridge_promotion_product (promotion_key, product_key, promotion_id, product_id)
SELECT
    pr.promotion_key,
    COALESCE(p.product_key, -1) AS product_key,
    s.promotion_id,
    s.product_id
FROM staging.stg_promotion_products AS s
JOIN dwh.dim_promotions AS pr ON pr.promotion_id = s.promotion_id
LEFT JOIN dwh.dim_products AS p ON p.product_id = s.product_id
ORDER BY s.promotion_id, s.product_id;
