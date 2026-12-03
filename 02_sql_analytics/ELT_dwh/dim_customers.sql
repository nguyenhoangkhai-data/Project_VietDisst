-- dim_customers · Khách hàng (SCD Type 1), kèm nhân viên phụ trách (SRC08) và mốc mua hàng.
--
-- Định nghĩa khách mới (ghi trong docs/04_kpi_definitions.md):
--   is_new_customer = khách gia nhập hệ thống (join_date) từ đầu kỳ dữ liệu (01/01/2024).
--   Không dùng "đơn đầu tiên trong dữ liệu" vì dữ liệu chỉ có năm 2024: cách đó biến
--   gần 2/3 khách thành "khách mới" ở tháng 1 dù họ đã mua từ trước.
-- Dòng customer_key = -1 "Không xác định".

DROP TABLE IF EXISTS dwh.dim_customers CASCADE;

CREATE TABLE dwh.dim_customers AS
WITH
data_start AS ( -- đầu kỳ dữ liệu = ngày 1/1 của năm có đơn sớm nhất
    SELECT DATE_TRUNC('year', MIN(order_date))::date AS start_date
    FROM staging.stg_sales_transactions
),
orders AS ( -- mốc mua hàng, chỉ tính đơn không hủy
    SELECT customer_id,
           MIN(order_date) AS first_order_date,
           COUNT(DISTINCT order_id) AS order_count
    FROM staging.stg_sales_transactions
    WHERE delivery_status <> 'Cancelled'
    GROUP BY customer_id
),
owner AS ( -- nhân viên phụ trách (mỗi khách 1 người, test stg_territory_one_owner_per_customer)
    SELECT DISTINCT ON (m.customer_id)
        m.customer_id, m.employee_id, e.full_name
    FROM staging.stg_territory_mapping AS m
    LEFT JOIN (
        SELECT DISTINCT ON (employee_id) employee_id, full_name
        FROM staging.stg_employee_master
        ORDER BY employee_id, effective_date DESC
    ) AS e USING (employee_id)
    ORDER BY m.customer_id, m.effective_date DESC
)
SELECT
    ROW_NUMBER() OVER (ORDER BY c.customer_id) AS customer_key,   -- khóa thay thế 1, 2, 3...
    c.customer_id,
    c.customer_name,
    c.customer_id || ' · ' || c.customer_name AS customer_label,   -- CUS00001 · Tên khách
    c.customer_type,
    c.channel,
    c.province,
    c.region,
    c.address,
    c.phone,
    c.tax_code,
    c.join_date,
    c.join_date >= d.start_date AS is_new_customer,                 -- gia nhập từ đầu kỳ dữ liệu
    c.credit_limit,
    c.status,
    o.employee_id AS assigned_employee_id,                          -- nhân viên phụ trách theo SRC08
    o.full_name AS assigned_employee_name,
    s.first_order_date,                                             -- đơn không hủy đầu tiên trong dữ liệu
    COALESCE(s.order_count, 0)::integer AS order_count,             -- số đơn không hủy
    s.customer_id IS NOT NULL AS has_orders
FROM staging.stg_customer_master AS c
CROSS JOIN data_start AS d
LEFT JOIN orders AS s USING (customer_id)
LEFT JOIN owner AS o USING (customer_id);

INSERT INTO dwh.dim_customers (
    customer_key, customer_id, customer_name, customer_label, customer_type, channel, region, status,
    is_new_customer, has_orders
)
VALUES (-1, 'UNKNOWN', 'Không xác định', 'Không xác định', 'Không xác định', 'Không xác định',
        'Không xác định', 'Unknown', FALSE, FALSE);

ALTER TABLE dwh.dim_customers
    ADD PRIMARY KEY (customer_key),
    ADD UNIQUE (customer_id),
    ALTER COLUMN customer_id SET NOT NULL;
