-- dim_products · Danh mục sản phẩm (SCD Type 1: ghi đè bằng dữ liệu mới nhất).
-- Dòng product_key = -1 "Không xác định" nhận các mã sản phẩm không có trong danh mục.

DROP TABLE IF EXISTS dwh.dim_products CASCADE;

CREATE TABLE dwh.dim_products AS
SELECT
    ROW_NUMBER() OVER (ORDER BY product_id) AS product_key,   -- khóa thay thế 1, 2, 3...
    product_id,
    product_name,
    product_id || ' · ' || product_name AS product_label,     -- PRD0001 · Tên sản phẩm
    category,
    sub_category,
    unit,
    unit_price,                                               -- giá niêm yết
    cost_price,                                               -- giá vốn
    weight_gram,
    status,
    launch_date
FROM staging.stg_product_master;

-- Dòng Unknown: mã không tìm thấy khi join không làm mất dòng fact.
INSERT INTO dwh.dim_products (product_key, product_id, product_name, product_label, category, sub_category, status)
VALUES (-1, 'UNKNOWN', 'Không xác định', 'Không xác định', 'Không xác định', 'Không xác định', 'Unknown');

ALTER TABLE dwh.dim_products
    ADD PRIMARY KEY (product_key),
    ADD UNIQUE (product_id),
    ALTER COLUMN product_id SET NOT NULL;
