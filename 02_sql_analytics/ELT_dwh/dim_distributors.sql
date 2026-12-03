-- dim_distributors · Nhà phân phối, cấu trúc SCD Type 2.
-- SRC06 chỉ là một bản chụp nên mỗi NPP có 1 dòng, hiệu lực từ đầu kỳ dữ liệu (01/01/2024) đến 31/12/9999;
-- khi có bản danh mục mới, dòng cũ sẽ được đóng như dim_employees.
-- Kèm thông tin Sales Supervisor quản lý NPP (dùng cho phân quyền RLS "Quản lý nhà phân phối").
-- Dòng distributor_key = -1 "Không xác định".

DROP TABLE IF EXISTS dwh.dim_distributors CASCADE;

CREATE TABLE dwh.dim_distributors AS
WITH
data_start AS (
    SELECT DATE_TRUNC('year', MIN(order_date))::date AS start_date
    FROM staging.stg_distributor_orders
),
supervisor AS ( -- thông tin mới nhất của supervisor
    SELECT DISTINCT ON (employee_id) employee_id, full_name
    FROM staging.stg_employee_master
    ORDER BY employee_id, effective_date DESC
)
SELECT
    ROW_NUMBER() OVER (ORDER BY d.distributor_id) AS distributor_key,   -- khóa thay thế 1, 2, 3...
    d.distributor_id,
    d.distributor_name,
    d.distributor_id || ' · ' || d.distributor_name AS distributor_label,   -- DIS0001 · Tên NPP
    d.tier,
    d.channel,
    d.province,
    d.region,
    d.contact_person,
    d.phone,
    d.email,
    d.tax_code,
    d.join_date,
    d.credit_limit,
    d.status,
    d.assigned_supervisor_id,
    s.full_name AS supervisor_name,
    p.start_date AS effective_from,
    DATE '9999-12-31' AS effective_to,
    TRUE AS is_current
FROM staging.stg_distributor_master AS d
CROSS JOIN data_start AS p
LEFT JOIN supervisor AS s ON s.employee_id = d.assigned_supervisor_id;

INSERT INTO dwh.dim_distributors (
    distributor_key, distributor_id, distributor_name, distributor_label, tier, channel, region, status,
    effective_from, effective_to, is_current
)
VALUES (-1, 'UNKNOWN', 'Không xác định', 'Không xác định', 'Không xác định', 'Không xác định',
        'Không xác định', 'Unknown', DATE '1900-01-01', DATE '9999-12-31', TRUE);

ALTER TABLE dwh.dim_distributors
    ADD PRIMARY KEY (distributor_key),
    ADD UNIQUE (distributor_id, effective_from),
    ADD CHECK (effective_to >= effective_from),
    ALTER COLUMN distributor_id SET NOT NULL,
    ALTER COLUMN effective_from SET NOT NULL,
    ALTER COLUMN effective_to SET NOT NULL,
    ALTER COLUMN is_current SET NOT NULL;
