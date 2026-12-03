CREATE SCHEMA IF NOT EXISTS raw;       -- Bronze: dữ liệu nguyên bản, toàn text
CREATE SCHEMA IF NOT EXISTS staging;   -- Silver: làm sạch, ép kiểu, kiểm tra chất lượng
CREATE SCHEMA IF NOT EXISTS dwh;       -- Gold: dim, fact, mart

-- Nhật ký nạp dữ liệu: mỗi lần nạp một bảng raw ghi một dòng.
CREATE TABLE IF NOT EXISTS raw.ingest_log (
    log_id             BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    batch_id           UUID NOT NULL,          -- mỗi lần chạy loader cho 1 nguồn có 1 batch_id
    source_name        TEXT NOT NULL,          -- tên bảng raw nhận dữ liệu
    source_code        TEXT,                   -- SRC01 ... SRC10
    source_file        TEXT NOT NULL,
    source_platform    TEXT NOT NULL,          -- google_drive
    source_sheets      TEXT,                   -- các sheet đã nạp
    file_checksum      TEXT,                   -- SHA-256 nội dung file
    source_modified_at TIMESTAMPTZ,            -- thời điểm sửa file nguồn
    rows_loaded        BIGINT NOT NULL CHECK (rows_loaded >= 0),
    status             TEXT NOT NULL CHECK (status IN ('SUCCESS', 'FAILED', 'SKIPPED')),
    duration_sec       NUMERIC(12, 3),
    error_message      TEXT,
    column_list        TEXT,                   -- cột của lần nạp này
    schema_change      TEXT,                   -- cột mới/thiếu so với bảng raw
    logged_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Nhật ký chạy pipeline: mỗi lần chạy run_pipeline.py ghi một dòng.
-- ingest_log chỉ biết bước bronze; bảng này cho biết cả lần chạy có tới được serving hay không.
CREATE TABLE IF NOT EXISTS raw.pipeline_run (
    run_id        BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    started_at    TIMESTAMPTZ NOT NULL,
    finished_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    duration_sec  NUMERIC(12, 3),
    status        TEXT NOT NULL CHECK (status IN ('SUCCESS', 'FAILED')),
    steps         TEXT NOT NULL,          -- các bước được yêu cầu, ví dụ init, bronze, silver, gold, serving
    failed_step   TEXT,                   -- bước bị lỗi; NULL nếu thành công
    error_message TEXT
);
