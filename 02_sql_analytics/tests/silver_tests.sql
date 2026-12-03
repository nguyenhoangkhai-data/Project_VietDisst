-- Test chất lượng tầng Silver (schema staging): 17 test.
-- Mỗi test là một câu SELECT trả về các dòng vi phạm. Chạy từng câu trong DBeaver sau mỗi lần nạp dữ liệu mới.
--   Phần A: phải trả về 0 dòng. Có dòng thì sửa dữ liệu hoặc SQL rồi chạy lại từ bước silver.
--   Phần B: vấn đề đã biết của dữ liệu nguồn, đã xử lý ở Gold. Có dòng là bình thường; số dòng dùng để theo dõi.
-- Ép kiểu không cần test: file stg_*.sql ép kiểu trực tiếp, giá trị sai định dạng làm bước silver dừng ngay.

-- =====================================================================
-- A. Phải trả về 0 dòng
-- =====================================================================

-- 1. silver_tables_not_empty: mọi bảng staging có dữ liệu
SELECT 'stg_sales_transactions' AS empty_table WHERE NOT EXISTS (SELECT 1 FROM staging.stg_sales_transactions)
UNION ALL SELECT 'stg_sales_targets_versioned' WHERE NOT EXISTS (SELECT 1 FROM staging.stg_sales_targets_versioned)
UNION ALL SELECT 'stg_customer_master' WHERE NOT EXISTS (SELECT 1 FROM staging.stg_customer_master)
UNION ALL SELECT 'stg_product_master' WHERE NOT EXISTS (SELECT 1 FROM staging.stg_product_master)
UNION ALL SELECT 'stg_distributor_orders' WHERE NOT EXISTS (SELECT 1 FROM staging.stg_distributor_orders)
UNION ALL SELECT 'stg_distributor_master' WHERE NOT EXISTS (SELECT 1 FROM staging.stg_distributor_master)
UNION ALL SELECT 'stg_employee_master' WHERE NOT EXISTS (SELECT 1 FROM staging.stg_employee_master)
UNION ALL SELECT 'stg_employee_change_log' WHERE NOT EXISTS (SELECT 1 FROM staging.stg_employee_change_log)
UNION ALL SELECT 'stg_territory_mapping' WHERE NOT EXISTS (SELECT 1 FROM staging.stg_territory_mapping)
UNION ALL SELECT 'stg_return_transactions' WHERE NOT EXISTS (SELECT 1 FROM staging.stg_return_transactions)
UNION ALL SELECT 'stg_promotion_program' WHERE NOT EXISTS (SELECT 1 FROM staging.stg_promotion_program)
UNION ALL SELECT 'stg_promotion_products' WHERE NOT EXISTS (SELECT 1 FROM staging.stg_promotion_products);

-- 2. silver_primary_keys: khóa của từng bảng không NULL và không trùng
SELECT 'stg_sales_transactions' AS table_name, CONCAT_WS('|', order_id, product_id) AS key_value, COUNT(*) AS n
FROM staging.stg_sales_transactions GROUP BY order_id, product_id HAVING COUNT(*) > 1 OR order_id IS NULL OR product_id IS NULL
UNION ALL SELECT 'stg_sales_targets_versioned', CONCAT_WS('|', employee_id, year, month, plan_version), COUNT(*)
FROM staging.stg_sales_targets_versioned GROUP BY employee_id, year, month, plan_version
HAVING COUNT(*) > 1 OR employee_id IS NULL OR year IS NULL OR month IS NULL OR plan_version IS NULL
UNION ALL SELECT 'stg_customer_master', customer_id, COUNT(*)
FROM staging.stg_customer_master GROUP BY customer_id HAVING COUNT(*) > 1 OR customer_id IS NULL
UNION ALL SELECT 'stg_product_master', product_id, COUNT(*)
FROM staging.stg_product_master GROUP BY product_id HAVING COUNT(*) > 1 OR product_id IS NULL
UNION ALL SELECT 'stg_distributor_orders', CONCAT_WS('|', order_id, product_id), COUNT(*)
FROM staging.stg_distributor_orders GROUP BY order_id, product_id HAVING COUNT(*) > 1 OR order_id IS NULL OR product_id IS NULL
UNION ALL SELECT 'stg_distributor_master', distributor_id, COUNT(*)
FROM staging.stg_distributor_master GROUP BY distributor_id HAVING COUNT(*) > 1 OR distributor_id IS NULL
UNION ALL SELECT 'stg_employee_master', CONCAT_WS('|', employee_id, version), COUNT(*)
FROM staging.stg_employee_master GROUP BY employee_id, version HAVING COUNT(*) > 1 OR employee_id IS NULL OR version IS NULL
UNION ALL SELECT 'stg_employee_change_log', CONCAT_WS('|', employee_id, effective_date), COUNT(*)
FROM staging.stg_employee_change_log GROUP BY employee_id, effective_date HAVING COUNT(*) > 1 OR employee_id IS NULL OR effective_date IS NULL
UNION ALL SELECT 'stg_territory_mapping', territory_id, COUNT(*)
FROM staging.stg_territory_mapping GROUP BY territory_id HAVING COUNT(*) > 1 OR territory_id IS NULL
UNION ALL SELECT 'stg_return_transactions', return_id, COUNT(*)
FROM staging.stg_return_transactions GROUP BY return_id HAVING COUNT(*) > 1 OR return_id IS NULL
UNION ALL SELECT 'stg_promotion_program', promotion_id, COUNT(*)
FROM staging.stg_promotion_program GROUP BY promotion_id HAVING COUNT(*) > 1 OR promotion_id IS NULL;

-- 3. stg_territory_one_owner_per_customer: mỗi khách chỉ có 1 nhân viên phụ trách trong cùng khoảng hiệu lực (dim_customers dựa vào điều này)
SELECT customer_id, effective_date, COUNT(*) AS n
FROM staging.stg_territory_mapping
GROUP BY customer_id, effective_date
HAVING COUNT(*) > 1;

-- 4. silver_accepted_values: trạng thái không trống và nằm trong danh mục mà Gold dùng để lọc doanh thu, hàng trả, kế hoạch
SELECT 'sales.delivery_status' AS check_name, CONCAT_WS('|', order_id, product_id) AS key_value, delivery_status AS value
FROM staging.stg_sales_transactions WHERE COALESCE(delivery_status, '') NOT IN ('Delivered', 'Delivering', 'Cancelled')
UNION ALL SELECT 'distributor.delivery_status', CONCAT_WS('|', order_id, product_id), delivery_status
FROM staging.stg_distributor_orders WHERE COALESCE(delivery_status, '') NOT IN ('Delivered', 'Partial', 'Cancelled')
UNION ALL SELECT 'distributor.ontime_delivery/payment_terms', CONCAT_WS('|', order_id, product_id), payment_terms
FROM staging.stg_distributor_orders WHERE ontime_delivery IS NULL OR payment_terms_days IS NULL
UNION ALL SELECT 'return.status', return_id, status
FROM staging.stg_return_transactions WHERE COALESCE(status, '') NOT IN ('Đã xử lý', 'Đang xử lý', 'Từ chối')
UNION ALL SELECT DISTINCT 'target.plan_version', plan_version, plan_version
FROM staging.stg_sales_targets_versioned WHERE COALESCE(plan_version, '') !~ '^v[0-9]+$';

-- 5. silver_ranges: số lượng, đơn giá > 0; tiền không âm; chiết khấu 0–100%; giao không vượt đặt; ngày giao không trước ngày đặt
SELECT 'sales' AS source, CONCAT_WS('|', order_id, product_id) AS key_value
FROM staging.stg_sales_transactions
WHERE quantity <= 0 OR unit_price <= 0 OR discount_pct NOT BETWEEN 0 AND 100
   OR net_amount < 0 OR gross_amount < 0 OR discount_amount < 0
UNION ALL SELECT 'distributor', CONCAT_WS('|', order_id, product_id)
FROM staging.stg_distributor_orders
WHERE qty_ordered <= 0 OR qty_delivered < 0 OR qty_delivered > qty_ordered
   OR expected_delivery_date < order_date OR actual_delivery_date < order_date;

-- 6. silver_foreign_keys: đơn bán có khách, nhân viên, sản phẩm trong danh mục; phiếu trả nối được về dòng bán gốc
SELECT 'sales' AS source, CONCAT_WS('|', s.order_id, s.product_id) AS key_value
FROM staging.stg_sales_transactions AS s
WHERE NOT EXISTS (SELECT 1 FROM staging.stg_customer_master AS c WHERE c.customer_id = s.customer_id)
   OR NOT EXISTS (SELECT 1 FROM staging.stg_employee_master AS e WHERE e.employee_id = s.employee_id)
   OR NOT EXISTS (SELECT 1 FROM staging.stg_product_master AS p WHERE p.product_id = s.product_id)
UNION ALL SELECT 'return', r.return_id
FROM staging.stg_return_transactions AS r
WHERE NOT EXISTS (SELECT 1 FROM staging.stg_sales_transactions AS s
                  WHERE s.order_id = r.original_order_id AND s.product_id = r.product_id);

-- 7. br_returns_consistent_with_original_line: phiếu trả cùng khách/nhân viên/vùng/đơn giá với dòng gốc, trả sau ngày đặt, không quá số đã bán, dòng gốc đã giao
SELECT r.return_id, r.original_order_id, r.product_id
FROM staging.stg_return_transactions AS r
JOIN staging.stg_sales_transactions AS s ON s.order_id = r.original_order_id AND s.product_id = r.product_id
WHERE r.customer_id <> s.customer_id OR r.employee_id <> s.employee_id OR r.region <> s.region
   OR r.unit_price <> s.unit_price OR r.return_date < s.order_date
   OR r.return_quantity > s.quantity OR s.delivery_status <> 'Delivered';

-- 8. br_sales_amount_arithmetic: gross = số lượng × đơn giá; net = gross − chiết khấu (cho phép lệch do làm tròn)
SELECT order_id, product_id, quantity, unit_price, gross_amount, discount_amount, net_amount
FROM staging.stg_sales_transactions
WHERE ABS(gross_amount - quantity * unit_price) > 1
   OR ABS(net_amount - (gross_amount - discount_amount)) > 100;

-- 9. br_target_versions_cover_every_month: tháng nào của năm kế hoạch cũng có ít nhất một phiên bản còn hiệu lực
SELECT y.year, m.month
FROM (SELECT DISTINCT year FROM staging.stg_sales_targets_versioned) AS y
CROSS JOIN generate_series(1, 12) AS m(month)
WHERE NOT EXISTS (
    SELECT 1 FROM staging.stg_sales_targets_versioned AS t
    WHERE t.year = y.year AND t.month = m.month
      AND MAKE_DATE(t.year, t.month, 1) BETWEEN t.effective_from AND t.effective_to
);

-- 10. br_employee_changes_match_change_log: nhân viên đổi vùng/nhóm/trạng thái giữa v1 và v2 đúng bằng Change_Log (SCD2 dựa vào điều này)
WITH v1 AS (SELECT * FROM staging.stg_employee_master WHERE version = 'v1'),
     v2 AS (SELECT * FROM staging.stg_employee_master WHERE version = 'v2'),
     diff AS (
         SELECT v2.employee_id, v2.region, v2.team, v2.status
         FROM v1 JOIN v2 USING (employee_id)
         WHERE (v1.region, v1.team, v1.status, v1."position") IS DISTINCT FROM (v2.region, v2.team, v2.status, v2."position")
     )
SELECT COALESCE(d.employee_id, c.employee_id) AS employee_id,
       CASE WHEN d.employee_id IS NULL THEN 'có trong Change_Log nhưng v1 = v2'
            WHEN c.employee_id IS NULL THEN 'v1 ≠ v2 nhưng không có trong Change_Log'
            ELSE 'vùng/nhóm mới khác v2' END AS reason
FROM diff AS d
FULL JOIN staging.stg_employee_change_log AS c ON c.employee_id = d.employee_id
WHERE d.employee_id IS NULL OR c.employee_id IS NULL
   OR (c.change_type = 'Chuyển vùng' AND (c.new_region IS DISTINCT FROM d.region OR c.new_team IS DISTINCT FROM d.team))
   OR (c.change_type = 'Nghỉ việc' AND d.status <> 'Resigned');

-- =====================================================================
-- B. Vấn đề đã biết của dữ liệu nguồn (có dòng là bình thường; số dòng với dữ liệu mẫu ghi trong ngoặc)
-- =====================================================================

-- 11. br_returns_capped_at_period_end: ngày có số phiếu trả gấp hơn 5 lần trung vị, tức phiếu dồn về 31/12/2024 (230)
WITH daily AS (SELECT return_date, COUNT(*) AS n FROM staging.stg_return_transactions GROUP BY return_date),
     stats AS (SELECT PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY n) AS median_n FROM daily)
SELECT r.return_id, r.return_date, d.n AS returns_that_day, s.median_n
FROM staging.stg_return_transactions AS r
JOIN daily AS d USING (return_date)
CROSS JOIN stats AS s
WHERE d.n > 5 * s.median_n;

-- 12. br_distributor_cancelled_has_delivery: dòng Cancelled vẫn có số lượng giao hoặc ngày giao; Gold loại khỏi fill rate (1.740)
SELECT order_id, product_id, qty_delivered, actual_delivery_date
FROM staging.stg_distributor_orders
WHERE delivery_status = 'Cancelled' AND (qty_delivered > 0 OR actual_delivery_date IS NOT NULL);

-- 13. br_distributor_ontime_flag_mismatch: cờ ontime_delivery khác phép so sánh ngày giao ≤ ngày hẹn; Gold dùng phép so sánh ngày (168)
SELECT order_id, product_id, ontime_delivery, expected_delivery_date, actual_delivery_date
FROM staging.stg_distributor_orders
WHERE delivery_status <> 'Cancelled'
  AND ontime_delivery IS DISTINCT FROM (actual_delivery_date <= expected_delivery_date);

-- 14. br_employee_sales_after_resign_date: nhân viên nghỉ việc vẫn có đơn sau ngày nghỉ, đến hết 30/06 (547)
SELECT s.order_id, s.product_id, s.employee_id, e.resign_date, s.order_date
FROM staging.stg_sales_transactions AS s
JOIN staging.stg_employee_master AS e
  ON e.employee_id = s.employee_id AND e.version = 'v2' AND e.resign_date IS NOT NULL
WHERE s.order_date > e.resign_date;

-- 15. br_customer_orders_before_join_date: đơn bán trước ngày khách gia nhập, ảnh hưởng định nghĩa khách mới (638)
SELECT s.order_id, s.product_id, s.customer_id, c.join_date, s.order_date
FROM staging.stg_sales_transactions AS s
JOIN staging.stg_customer_master AS c ON c.customer_id = s.customer_id
WHERE s.order_date < c.join_date;

-- 16. br_sales_by_non_assigned_employee: đơn do nhân viên không phụ trách khách đó bán, theo bảng phân công SRC08 (4.192)
SELECT s.order_id, s.product_id, s.employee_id AS seller, m.employee_id AS assigned_employee
FROM staging.stg_sales_transactions AS s
JOIN staging.stg_territory_mapping AS m ON m.customer_id = s.customer_id
WHERE m.employee_id <> s.employee_id;

-- 17. br_supervisor_region_mismatch: NPP do supervisor ở vùng khác quản lý; RLS lọc theo supervisor, không theo vùng (89)
SELECT d.distributor_id, d.region AS distributor_region, e.region AS supervisor_region
FROM staging.stg_distributor_master AS d
JOIN staging.stg_employee_master AS e ON e.employee_id = d.assigned_supervisor_id AND e.version = 'v1'
WHERE d.region <> e.region;
