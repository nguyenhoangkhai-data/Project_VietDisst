from datetime import datetime, timezone
from pathlib import Path
import os
import re
import uuid
from dotenv import load_dotenv
from sqlalchemy import create_engine, Text, DateTime, text
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.engine import URL

ROOT = Path(__file__).resolve().parents[2]
load_dotenv(ROOT / ".env")

# Cột truy vết gắn vào mọi bảng raw. Kiểu PostgreSQL dùng khi bảng cần thêm cột mới.
METADATA_COLUMNS = {
    "_source_file": "TEXT",
    "_source_sheet": "TEXT",
    "_source_platform": "TEXT",
    "_source_modified_at": "TIMESTAMPTZ",
    "_file_checksum": "TEXT",
    "_ingested_at": "TIMESTAMPTZ",
    "_batch_id": "UUID",
}

NAME_PATTERN = re.compile(r"[a-z][a-z0-9_]*")


def get_engine():
    '''Chuẩn bị kết nối PostgreSQL (thông tin đăng nhập đọc từ .env).'''
    url = URL.create(
        "postgresql+psycopg2",
        username=os.environ["DB_USER"],
        password=os.environ["DB_PASSWORD"],
        host=os.environ["DB_HOST"],
        port=int(os.environ["DB_PORT"]),
        database=os.environ["DB_NAME"],
    )
    return create_engine(url)


def add_metadata(df, file_name, platform, batch_id, sheet_name="",
                 source_modified_at=None, file_checksum=None):
    '''Gắn thông tin truy vết cho dữ liệu.'''
    if set(METADATA_COLUMNS).intersection(df.columns):
        raise ValueError("Tên cột nguồn trùng metadata; cần mapping rõ ràng")
    result = df.copy()
    result["_source_file"] = file_name
    result["_source_sheet"] = sheet_name or None
    result["_source_platform"] = platform
    result["_source_modified_at"] = source_modified_at
    result["_file_checksum"] = file_checksum
    result["_ingested_at"] = datetime.now(timezone.utc)
    result["_batch_id"] = uuid.UUID(str(batch_id))
    return result


def _check_name(name, kind="bảng"):
    if not NAME_PATTERN.fullmatch(name):
        raise ValueError(f"Tên {kind} không hợp lệ: {name}")


def get_table_columns(conn, table_name, schema="raw"):
    '''Danh sách cột hiện có của một bảng; trả về [] nếu bảng chưa tồn tại.'''
    rows = conn.execute(text("""
        SELECT column_name
        FROM information_schema.columns
        WHERE table_schema = :schema AND table_name = :table
        ORDER BY ordinal_position
    """), {"schema": schema, "table": table_name}).scalars().all()
    return list(rows)


def ensure_raw_columns(conn, table_name, columns):
    '''So danh sách cột với bảng raw đang có và thêm cột còn thiếu.

    Bronze chỉ thêm cột, không xóa hay đổi kiểu, để các batch cũ vẫn đọc được.
    Trả về (cột mới thêm, cột của bảng mà file lần này không có).
    '''
    _check_name(table_name)
    existing = get_table_columns(conn, table_name)
    if not existing:
        return [], []  # bảng chưa có: to_sql sẽ tạo mới
    added = []
    for col in columns:
        if col in existing:
            continue
        col_type = METADATA_COLUMNS.get(col, "TEXT")
        safe_col = str(col).replace('"', '""')
        conn.execute(text(f'ALTER TABLE raw."{table_name}" ADD COLUMN "{safe_col}" {col_type}'))
        added.append(col)
    missing = [col for col in existing if col not in columns]
    return added, missing


def load_to_bronze(df, table_name, conn):
    '''Nạp DataFrame vào bảng raw (append, mọi cột nguồn kiểu text).'''
    _check_name(table_name)
    if not df.columns.is_unique:
        raise ValueError("Tên cột bị trùng")
    if any(len(str(col).encode("utf-8")) > 63 for col in df.columns):
        raise ValueError("Tên cột quá dài; cần mapping trước khi nạp")

    types = {col: Text() for col in df.columns}
    types["_ingested_at"] = DateTime(timezone=True)
    types["_source_modified_at"] = DateTime(timezone=True)
    types["_batch_id"] = UUID(as_uuid=True)
    df.to_sql(
        table_name, con=conn, schema="raw", if_exists="append",
        index=False, dtype=types, chunksize=1000,
    )
    return len(df)


def write_log(conn, batch_id, source_name, source_file,
              rows_loaded, status, duration_sec, error_message=None,
              source_code=None, source_platform="google_drive",
              source_sheets=None, file_checksum=None,
              source_modified_at=None, column_list=None, schema_change=None):
    '''Ghi lịch sử nạp dữ liệu vào raw.ingest_log (một dòng cho mỗi bảng raw).'''
    conn.execute(text("""
        INSERT INTO raw.ingest_log (
            batch_id, source_name, source_file, source_platform,
            rows_loaded, status, duration_sec, error_message,
            source_code, source_sheets, file_checksum, source_modified_at,
            column_list, schema_change
        ) VALUES (
            :batch_id, :source_name, :source_file, :source_platform,
            :rows_loaded, :status, :duration_sec, :error_message,
            :source_code, :source_sheets, :file_checksum, :source_modified_at,
            :column_list, :schema_change
        )
    """), {
        "batch_id": str(batch_id), "source_name": source_name,
        "source_file": source_file, "source_platform": source_platform,
        "rows_loaded": rows_loaded, "status": status,
        "duration_sec": duration_sec, "error_message": error_message,
        "source_code": source_code, "source_sheets": source_sheets,
        "file_checksum": file_checksum,
        "source_modified_at": source_modified_at,
        "column_list": column_list, "schema_change": schema_change,
    })


def find_loaded_batch(conn, source_code, file_checksum):
    '''Trả về batch SUCCESS gần nhất của nguồn nếu nó có cùng checksum; None nếu khác.

    Chỉ so với lần nạp thành công gần nhất: nếu giữa chừng đã nạp một file khác,
    file cũ quay lại vẫn được nạp để tầng Silver luôn đọc đúng file hiện hành.
    '''
    row = conn.execute(text("""
        SELECT batch_id, file_checksum
        FROM raw.ingest_log
        WHERE source_code = :code
          AND status = 'SUCCESS'
        ORDER BY logged_at DESC, log_id DESC
        LIMIT 1
    """), {"code": source_code}).first()
    if row is not None and row.file_checksum == file_checksum:
        return row.batch_id
    return None


def run_sql_file(engine, path):
    '''Chạy cả file SQL trong một transaction; một lệnh lỗi thì rollback toàn bộ file.'''
    sql = Path(path).read_text(encoding="utf-8")
    with engine.begin() as conn:
        # no_parameters: ký tự % trong SQL không bị hiểu là tham số
        conn.execution_options(no_parameters=True).exec_driver_sql(sql)