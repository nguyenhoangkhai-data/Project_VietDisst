"""Các bước profiling dùng chung cho các bảng nguồn."""

import re

import pandas as pd
from sqlalchemy import text

from utils.db_utils import get_engine


def _check_table(table_name):
    if not re.fullmatch(r"[a-z][a-z0-9_]*", table_name):
        raise ValueError("Tên bảng không hợp lệ")


def print_batch_summary(table_name):
    """Xem mỗi batch đã nạp bao nhiêu dòng vào bảng raw."""
    _check_table(table_name)
    engine = get_engine()
    with engine.connect() as conn:
        batch_summary = pd.read_sql_query(
            text(f"""
                SELECT
                    _batch_id,
                    _source_file,
                    COUNT(*) AS row_count,
                    MIN(_ingested_at) AS ingested_at
                FROM raw.{table_name}
                GROUP BY _batch_id, _source_file
                ORDER BY ingested_at DESC
            """),
            conn,
        )
    print(batch_summary.to_string(index=False))
    return batch_summary


def read_latest_batch(table_name):
    """Đọc batch SUCCESS mới nhất của một bảng raw (theo raw.ingest_log)."""
    _check_table(table_name)
    engine = get_engine()
    with engine.connect() as conn:
        batch_id = conn.execute(text("""
            SELECT batch_id
            FROM raw.ingest_log
            WHERE source_name = :table AND status = 'SUCCESS' AND rows_loaded > 0
            ORDER BY logged_at DESC, log_id DESC
            LIMIT 1
        """), {"table": table_name}).scalar_one_or_none()
        if batch_id is None:
            raise LookupError(f"raw.{table_name} chưa có batch SUCCESS nào")
        df = pd.read_sql_query(
            text(f"SELECT * FROM raw.{table_name} WHERE _batch_id = :batch"),
            conn, params={"batch": str(batch_id)},
        )
    # Bỏ cột metadata để profile đúng dữ liệu nguồn.
    return batch_id, df[[c for c in df.columns if not c.startswith("_")]]


def build_column_profile(df):
    """Lập bảng kiểm tra NULL, chuỗi rỗng, khoảng trắng và giá trị khác nhau."""
    # Phân loại các dạng dữ liệu thiếu/rỗng.
    text_view = df.astype("string")
    null_mask = df.isna()
    empty_mask = text_view.eq("").fillna(False)
    space_mask = text_view.apply(
        lambda col: col.str.fullmatch(r"\s+", na=False)
    )

    # Gộp các dạng trên để tính tổng số ô thiếu.
    missing_mask = null_mask | empty_mask | space_mask
    profile = df.mask(missing_mask)

    column_profile = pd.DataFrame({
        "dtype": df.dtypes,
        "null_rows": null_mask.sum(),
        "empty_rows": empty_mask.sum(),
        "space_rows": space_mask.sum(),
        "missing_rows": missing_mask.sum(),
        "missing_pct": missing_mask.mean().mul(100).round(2),
        "distinct_nonmissing": profile.nunique(),
    })

    return column_profile


def key_duplicates(df, key_columns):
    """Đếm số nhóm khóa bị trùng và số dòng dư theo khóa nghiệp vụ."""
    counts = df.groupby(key_columns, dropna=False).size()
    dup = counts[counts > 1]
    return {"duplicate_groups": int(len(dup)), "extra_rows": int((dup - 1).sum())}
