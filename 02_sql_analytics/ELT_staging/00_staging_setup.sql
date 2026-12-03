-- Chuẩn bị cho tầng Silver (schema staging). Chạy trước các file stg_*.sql.
-- Gồm: view chọn batch mới nhất của từng bảng raw.
--
-- Ép kiểu được viết trực tiếp trong từng file stg_*.sql, ví dụ NULLIF(BTRIM(order_date), '')::date.
-- Kiểm tra dữ liệu nguồn (02_sql_analytics/_profiling/profile_raw.py) cho thấy mọi ngày có dạng YYYY-MM-DD và mọi số là số thuần,
-- nên ép kiểu thẳng là đủ. Nếu dữ liệu mới có giá trị sai định dạng, câu lệnh sẽ dừng và
-- báo đúng giá trị lỗi, thay vì âm thầm biến nó thành NULL.

CREATE SCHEMA IF NOT EXISTS staging;

-- =========================================================================
-- 1. Batch mới nhất của mỗi bảng raw
--    Mỗi bảng raw lấy lần nạp SUCCESS gần nhất trong raw.ingest_log.
--    Các file stg_*.sql chỉ đọc batch này, nên nạp lại (--force) không làm trùng dữ liệu.
-- =========================================================================
CREATE OR REPLACE VIEW staging.v_latest_batch AS
SELECT DISTINCT ON (source_name)
    source_name AS raw_table,
    batch_id,
    source_code,
    source_file,
    rows_loaded,
    logged_at
FROM raw.ingest_log
WHERE status = 'SUCCESS'
  AND rows_loaded > 0
ORDER BY source_name, logged_at DESC, log_id DESC;
