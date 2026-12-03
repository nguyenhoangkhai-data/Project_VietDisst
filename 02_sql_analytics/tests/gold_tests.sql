-- Test chất lượng tầng Gold (schema dwh): 16 test về dimension, SCD2, fact, đối soát với Silver và mart.
-- Mỗi test là một câu SELECT trả về các dòng vi phạm. Chạy từng câu trong DBeaver sau mỗi lần nạp dữ liệu mới.
--   Phần A: phải trả về 0 dòng. Có dòng thì sửa SQL hoặc dữ liệu rồi chạy lại từ bước gold.
--   Phần B: cảnh báo phân tích, không phải lỗi pipeline. Có dòng là bình thường; số dòng dùng để theo dõi.

-- =====================================================================
-- A. Phải trả về 0 dòng
-- =====================================================================

-- 1. gold_unknown_member_present: mọi dim được fact tham chiếu đều có dòng key = -1 "Không xác định"
SELECT 'dim_products' AS dim_missing_unknown WHERE NOT EXISTS (SELECT 1 FROM dwh.dim_products WHERE product_key = -1)
UNION ALL SELECT 'dim_employees' WHERE NOT EXISTS (SELECT 1 FROM dwh.dim_employees WHERE employee_key = -1)
UNION ALL SELECT 'dim_customers' WHERE NOT EXISTS (SELECT 1 FROM dwh.dim_customers WHERE customer_key = -1)
UNION ALL SELECT 'dim_distributors' WHERE NOT EXISTS (SELECT 1 FROM dwh.dim_distributors WHERE distributor_key = -1);

-- 2. gold_dim_date_checkpoint: lịch đủ 2022–2026 (1.826 ngày); năm tài chính bắt đầu 01/09
SELECT 'dim_date có ' || COUNT(*) || ' ngày' AS issue
FROM dwh.dim_date
HAVING COUNT(*) <> 1826 OR MIN(full_date) <> DATE '2022-01-01' OR MAX(full_date) <> DATE '2026-12-31'
UNION ALL SELECT full_date || ' thuộc FY' || fiscal_year
FROM dwh.dim_date
WHERE (full_date IN (DATE '2023-10-01', DATE '2024-01-01', DATE '2024-08-31') AND fiscal_year <> 2023)
   OR (full_date = DATE '2024-09-01' AND fiscal_year <> 2024);

-- 3. gold_scd2_no_overlap_no_gap: các phiên bản của cùng một nhân viên/NPP nối tiếp nhau, không chồng, không hở ngày
WITH versions AS (
    SELECT 'EMP ' || employee_id AS business_key, effective_to,
           LEAD(effective_from) OVER (PARTITION BY employee_id ORDER BY effective_from) AS next_from
    FROM dwh.dim_employees WHERE employee_key <> -1
    UNION ALL
    SELECT 'NPP ' || distributor_id, effective_to,
           LEAD(effective_from) OVER (PARTITION BY distributor_id ORDER BY effective_from)
    FROM dwh.dim_distributors WHERE distributor_key <> -1
)
SELECT business_key, effective_to, next_from
FROM versions
WHERE next_from IS NOT NULL AND next_from <> effective_to + 1;

-- 4. gold_scd2_one_current_row: mỗi nhân viên/NPP có đúng 1 dòng is_current, dòng của nhân viên kết thúc 31/12/9999
SELECT 'EMP ' || employee_id AS business_key, COUNT(*) FILTER (WHERE is_current) AS current_rows
FROM dwh.dim_employees WHERE employee_key <> -1
GROUP BY employee_id
HAVING COUNT(*) FILTER (WHERE is_current) <> 1 OR MAX(effective_to) FILTER (WHERE is_current) <> DATE '9999-12-31'
UNION ALL SELECT 'NPP ' || distributor_id, COUNT(*) FILTER (WHERE is_current)
FROM dwh.dim_distributors WHERE distributor_key <> -1
GROUP BY distributor_id
HAVING COUNT(*) FILTER (WHERE is_current) <> 1;

-- 5. gold_scd2_employee_row_count: số dòng SCD2 = số nhân viên + số thay đổi trong Change_Log (dữ liệu 2024: 114 + 13 = 127)
SELECT actual, expected
FROM (SELECT (SELECT COUNT(*) FROM dwh.dim_employees WHERE employee_key <> -1) AS actual,
             (SELECT COUNT(DISTINCT employee_id) FROM staging.stg_employee_master)
           + (SELECT COUNT(*) FROM staging.stg_employee_change_log) AS expected) AS x
WHERE actual <> expected;

-- 6. gold_scd2_change_rows_match_change_log: dòng mới mang vùng/nhóm mới (chuyển vùng) hoặc trạng thái Resigned (nghỉ việc), mở từ ngày hiệu lực
SELECT c.employee_id, c.change_type, c.effective_date, e.region, e.team, e.status, e.effective_from
FROM staging.stg_employee_change_log AS c
LEFT JOIN dwh.dim_employees AS e ON e.employee_id = c.employee_id AND e.is_current
WHERE e.employee_key IS NULL
   OR e.effective_from <> c.effective_date
   OR (c.change_type = 'Chuyển vùng' AND (e.region <> c.new_region OR e.team <> c.new_team))
   OR (c.change_type = 'Nghỉ việc' AND e.status <> 'Resigned');

-- 7. gold_sales_employee_version_valid: mỗi dòng bán gắn với phiên bản nhân viên còn hiệu lực tại ngày đặt hàng (doanh số cũ giữ vùng cũ)
SELECT f.order_id, f.product_id, f.order_date, e.effective_from, e.effective_to
FROM dwh.fact_sales AS f
JOIN dwh.dim_employees AS e USING (employee_key)
WHERE f.employee_key <> -1
  AND f.order_date NOT BETWEEN e.effective_from AND e.effective_to;

-- 8. gold_returns_attributed_to_original_line: phiếu trả mang đúng nhân viên, khách, sản phẩm của dòng bán gốc, ghi theo ngày trả
SELECT r.return_id, r.return_date
FROM dwh.fact_returns AS r
JOIN dwh.fact_sales AS f ON f.sales_key = r.original_sales_key
WHERE r.employee_key <> f.employee_key
   OR r.customer_key <> f.customer_key
   OR r.product_key <> f.product_key
   OR r.date_key <> TO_CHAR(r.return_date, 'YYYYMMDD')::integer;

-- 9. gold_targets_version_flags: mỗi tháng đúng 1 phiên bản áp dụng; mỗi nhân viên × tháng đúng 1 dòng is_latest, tối đa 1 dòng is_effective
SELECT 'tháng ' || month_start_date || ' có ' || COUNT(DISTINCT plan_version) FILTER (WHERE is_effective) || ' phiên bản áp dụng' AS issue
FROM dwh.fact_targets
GROUP BY month_start_date
HAVING COUNT(DISTINCT plan_version) FILTER (WHERE is_effective) <> 1
UNION ALL SELECT employee_id || ' tháng ' || month_start_date || ': '
       || COUNT(*) FILTER (WHERE is_latest) || ' latest, ' || COUNT(*) FILTER (WHERE is_effective) || ' effective'
FROM dwh.fact_targets
GROUP BY employee_id, month_start_date
HAVING COUNT(*) FILTER (WHERE is_latest) <> 1 OR COUNT(*) FILTER (WHERE is_effective) > 1;

-- 10. gold_reconcile_facts_with_staging: số dòng và tổng tiền của fact bằng đúng staging (không mất, không nhân đôi dòng khi join)
WITH checks AS (
    SELECT 'fact_sales' AS fact,
           (SELECT COUNT(*) FROM staging.stg_sales_transactions) AS stg_rows, (SELECT COUNT(*) FROM dwh.fact_sales) AS fact_rows,
           (SELECT SUM(net_amount) FROM staging.stg_sales_transactions) AS stg_amount, (SELECT SUM(net_amount) FROM dwh.fact_sales) AS fact_amount
    UNION ALL SELECT 'fact_returns',
           (SELECT COUNT(*) FROM staging.stg_return_transactions), (SELECT COUNT(*) FROM dwh.fact_returns),
           (SELECT SUM(return_amount) FROM staging.stg_return_transactions), (SELECT SUM(return_amount) FROM dwh.fact_returns)
    UNION ALL SELECT 'fact_targets',
           (SELECT COUNT(*) FROM staging.stg_sales_targets_versioned), (SELECT COUNT(*) FROM dwh.fact_targets),
           (SELECT SUM(target_revenue) FROM staging.stg_sales_targets_versioned), (SELECT SUM(target_revenue) FROM dwh.fact_targets)
    UNION ALL SELECT 'fact_distributor_orders',
           (SELECT COUNT(*) FROM staging.stg_distributor_orders), (SELECT COUNT(*) FROM dwh.fact_distributor_orders),
           (SELECT SUM(delivered_amount) FROM staging.stg_distributor_orders), (SELECT SUM(delivered_amount) FROM dwh.fact_distributor_orders)
)
SELECT * FROM checks
WHERE stg_rows <> fact_rows OR stg_amount IS DISTINCT FROM fact_amount;

-- 11. gold_mart_sales_vs_target_reconcile: doanh thu đã giao, hàng trả đã xử lý và chỉ tiêu áp dụng trong mart bằng tổng tính từ fact
WITH m AS (SELECT SUM(delivered_revenue) AS mart_delivered, SUM(processed_returns) AS mart_returns, SUM(target_revenue) AS mart_target
           FROM dwh.mart_sales_vs_target),
     f AS (SELECT (SELECT SUM(net_amount) FROM dwh.fact_sales WHERE is_delivered) AS fact_delivered,
                  (SELECT SUM(return_amount) FROM dwh.fact_returns WHERE is_processed) AS fact_returns,
                  (SELECT SUM(target_revenue) FROM dwh.fact_targets WHERE is_effective) AS fact_target)
SELECT * FROM m CROSS JOIN f
WHERE mart_delivered IS DISTINCT FROM fact_delivered
   OR mart_returns IS DISTINCT FROM fact_returns
   OR mart_target IS DISTINCT FROM fact_target;

-- 12. gold_mart_distributor_reconcile: số dòng, số lượng đặt, số lượng giao đúng hẹn và giá trị giao trong mart khớp fact
WITH m AS (SELECT SUM(total_lines) AS mart_lines, SUM(qty_ordered) AS mart_qty, SUM(qty_delivered_ontime) AS mart_ontime,
                  SUM(delivered_amount) AS mart_delivered
           FROM dwh.mart_distributor_performance),
     f AS (SELECT COUNT(*) AS fact_lines, SUM(qty_ordered) FILTER (WHERE NOT is_cancelled) AS fact_qty,
                  SUM(qty_delivered_ontime) AS fact_ontime, SUM(delivered_amount) FILTER (WHERE NOT is_cancelled) AS fact_delivered
           FROM dwh.fact_distributor_orders)
SELECT * FROM m CROSS JOIN f
WHERE mart_lines <> fact_lines OR mart_qty <> fact_qty
   OR mart_ontime <> fact_ontime OR mart_delivered <> fact_delivered;

-- 13. gold_bridge_promotion_complete: bridge có đủ mọi cặp chương trình × sản phẩm tách từ applicable_products
SELECT s.promotion_id, s.product_id
FROM staging.stg_promotion_products AS s
WHERE NOT EXISTS (SELECT 1 FROM dwh.bridge_promotion_product AS b
                  WHERE b.promotion_id = s.promotion_id AND b.product_id = s.product_id);

-- =====================================================================
-- B. Cảnh báo phân tích (có dòng là bình thường; số dòng với dữ liệu mẫu ghi trong ngoặc)
-- =====================================================================

-- 14. gold_unknown_keys_in_facts: số dòng fact phải dùng key -1 vì mã không có trong danh mục (0)
SELECT 'fact_sales' AS fact, COUNT(*) AS unknown_rows
FROM dwh.fact_sales WHERE employee_key = -1 OR customer_key = -1 OR product_key = -1 HAVING COUNT(*) > 0
UNION ALL SELECT 'fact_returns', COUNT(*)
FROM dwh.fact_returns WHERE employee_key = -1 OR customer_key = -1 OR product_key = -1 HAVING COUNT(*) > 0
UNION ALL SELECT 'fact_targets', COUNT(*)
FROM dwh.fact_targets WHERE employee_key = -1 HAVING COUNT(*) > 0
UNION ALL SELECT 'fact_distributor_orders', COUNT(*)
FROM dwh.fact_distributor_orders WHERE distributor_key = -1 OR product_key = -1 HAVING COUNT(*) > 0
UNION ALL SELECT 'bridge_customer_employee', COUNT(*)
FROM dwh.bridge_customer_employee WHERE customer_key = -1 OR employee_key = -1 HAVING COUNT(*) > 0;

-- 15. gold_customers_without_owner: khách có mua hàng nhưng không có nhân viên phụ trách trong SRC08 (0)
SELECT customer_id, order_count, status
FROM dwh.dim_customers
WHERE customer_key <> -1 AND has_orders AND assigned_employee_id IS NULL;

-- 16. gold_promotions_not_comparable: chương trình bắt đầu quá sớm, không đủ dữ liệu trước kỳ để tính uplift (4)
SELECT promotion_id, channel_group, days_before_observed, duration_days
FROM dwh.mart_promotion_effect
WHERE NOT is_comparable;
