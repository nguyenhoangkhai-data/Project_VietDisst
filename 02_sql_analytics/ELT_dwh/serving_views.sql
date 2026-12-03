-- Lớp phục vụ Power BI: 15 view tiền tố v_ nằm trong schema dwh (Serving layer của đề bài).
-- Power BI chỉ đọc các view này, không đọc thẳng bảng. Mỗi view chọn sẵn cột cần cho báo cáo,
-- ép kiểu ổn định (tiền và số lượng sang double precision), thêm cột sắp xếp, và bỏ dữ liệu cá nhân
-- không cần thiết (địa chỉ, điện thoại, mã số thuế, ngày sinh).
-- Chạy SAU khi dựng Gold: DROP TABLE … CASCADE ở các file dwh xóa luôn các view phụ thuộc.

-- Xóa view cũ trước khi tạo lại, để thêm/bớt cột không bị lỗi "cannot change name of view column".
DROP VIEW IF EXISTS dwh.v_dim_date;
DROP VIEW IF EXISTS dwh.v_dim_employees;
DROP VIEW IF EXISTS dwh.v_dim_customers;
DROP VIEW IF EXISTS dwh.v_dim_products;
DROP VIEW IF EXISTS dwh.v_dim_distributors;
DROP VIEW IF EXISTS dwh.v_dim_region;
DROP VIEW IF EXISTS dwh.v_dim_promotions;
DROP VIEW IF EXISTS dwh.v_bridge_promotion_product;
DROP VIEW IF EXISTS dwh.v_bridge_customer_employee;
DROP VIEW IF EXISTS dwh.v_fact_sales;
DROP VIEW IF EXISTS dwh.v_fact_returns;
DROP VIEW IF EXISTS dwh.v_fact_targets;
DROP VIEW IF EXISTS dwh.v_fact_distributor_orders;
DROP VIEW IF EXISTS dwh.v_promotion_effect;
DROP VIEW IF EXISTS dwh.v_security_users;
DROP VIEW IF EXISTS dwh.v_pipeline_runs;  -- view cũ, không còn dùng


-- Chỉ lấy các năm có dữ liệu (bán hàng, trả hàng, chỉ tiêu, đơn NPP), để slicer năm/quý/tháng không hiện
-- những năm trống. Khi có thêm dữ liệu năm trước hoặc năm sau, view tự mở rộng (dùng được cho so cùng kỳ).
CREATE VIEW dwh.v_dim_date AS
WITH data_years AS (
    SELECT MIN(y) AS min_year, MAX(y) AS max_year
    FROM (
        SELECT EXTRACT(YEAR FROM order_date)::int AS y FROM dwh.fact_sales
        UNION ALL SELECT EXTRACT(YEAR FROM return_date)::int FROM dwh.fact_returns
        UNION ALL SELECT EXTRACT(YEAR FROM month_start_date)::int FROM dwh.fact_targets
        UNION ALL SELECT EXTRACT(YEAR FROM order_date)::int FROM dwh.fact_distributor_orders
    ) AS t
)
SELECT
    d.date_key, d.full_date AS date, d.month_start_date, d.week_start_date, d.calendar_month,
    d.year_month_key, d.month_label, d.month_name, d.week_label,
    d.fiscal_year * 10 + d.fiscal_quarter AS fiscal_quarter_key, d.fiscal_quarter_label
FROM dwh.dim_date AS d
CROSS JOIN data_years AS y
WHERE d.calendar_year BETWEEN y.min_year AND y.max_year;

CREATE VIEW dwh.v_dim_employees AS
SELECT
    employee_key, employee_id, employee_label, "position", position_group, region, team, email, change_type,
    effective_from, effective_to
FROM dwh.dim_employees;

CREATE VIEW dwh.v_dim_customers AS
SELECT
    customer_key, customer_label, customer_type, is_new_customer, assigned_employee_name, first_order_date
FROM dwh.dim_customers;

CREATE VIEW dwh.v_dim_products AS
SELECT
    product_key, product_id, product_label, category, sub_category, status
FROM dwh.dim_products;

CREATE VIEW dwh.v_dim_distributors AS
SELECT
    distributor_key, distributor_label, tier, channel, region, status, assigned_supervisor_id,
    supervisor_name
FROM dwh.dim_distributors;

-- Danh sách vùng dùng chung cho cả hai kênh (conformed dimension). Power BI nối bảng này với
-- dim_employees và dim_distributors, nên một slicer Vùng lọc được cả số bán trực tiếp lẫn số phân phối.
CREATE VIEW dwh.v_dim_region AS
SELECT
    region,
    CASE region WHEN 'Miền Bắc' THEN 1 WHEN 'Miền Trung' THEN 2 WHEN 'Miền Nam' THEN 3 ELSE 9 END AS region_sort
FROM (
    SELECT region FROM dwh.dim_employees
    UNION
    SELECT region FROM dwh.dim_distributors
) AS r;

CREATE VIEW dwh.v_dim_promotions AS
SELECT
    promotion_key, promotion_id, promotion_label, promotion_type,
    TO_CHAR(start_date, 'YYYYMMDD')::integer AS start_date_key, start_date, end_date,
    budget_vnd::double precision AS budget_vnd, actual_cost_vnd::double precision AS actual_cost_vnd
FROM dwh.dim_promotions;

CREATE VIEW dwh.v_bridge_promotion_product AS
SELECT promotion_key, product_key
FROM dwh.bridge_promotion_product;

CREATE VIEW dwh.v_bridge_customer_employee AS
SELECT
    customer_key, employee_key
FROM dwh.bridge_customer_employee;

CREATE VIEW dwh.v_fact_sales AS
SELECT
    order_id, date_key, order_date, employee_key, customer_key, product_key,
    quantity::double precision AS quantity, net_amount::double precision AS net_amount,
    is_delivered, is_cancelled, is_promo_period
FROM dwh.fact_sales;

CREATE VIEW dwh.v_fact_returns AS
SELECT
    date_key, employee_key, customer_key, product_key, return_quantity::double precision AS return_quantity,
    return_amount::double precision AS return_amount, status, is_processed
FROM dwh.fact_returns;

CREATE VIEW dwh.v_fact_targets AS
SELECT
    employee_key, date_key, month_start_date, employee_id, plan_version, version_number, version_date,
    effective_from, effective_to, target_revenue::double precision AS target_revenue,
    is_effective
FROM dwh.fact_targets;

CREATE VIEW dwh.v_fact_distributor_orders AS
SELECT
    order_id, date_key, order_date, distributor_key, product_key,
    qty_ordered::double precision AS qty_ordered, qty_delivered::double precision AS qty_delivered,
    qty_delivered_ontime::double precision AS qty_delivered_ontime,
    ordered_amount::double precision AS ordered_amount,
    delivered_amount::double precision AS delivered_amount, promised_days, lead_time_days, delivery_status,
    is_cancelled, is_ontime, is_promo_period
FROM dwh.fact_distributor_orders;

CREATE VIEW dwh.v_promotion_effect AS
SELECT
    promotion_key, channel_group, is_comparable, revenue_during::double precision AS revenue_during,
    revenue_before::double precision AS revenue_before,
    avg_daily_during::double precision AS avg_daily_during,
    avg_daily_before::double precision AS avg_daily_before, uplift_pct::double precision AS uplift_pct,
    incremental_revenue::double precision AS incremental_revenue
FROM dwh.mart_promotion_effect;

-- Bảng phân quyền: email đăng nhập → nhân viên, vùng, nhóm (dòng hiện hành).
-- Dùng trong các role RLS động; ẩn trong Power BI.
CREATE VIEW dwh.v_security_users AS
SELECT
    email, employee_id, region, team
FROM dwh.dim_employees
WHERE is_current AND employee_key <> -1 AND email IS NOT NULL;
