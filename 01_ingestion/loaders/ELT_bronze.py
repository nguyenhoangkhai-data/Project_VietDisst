from hashlib import sha256
from pathlib import Path
import time
import tomllib
import uuid

from utils.file_parser import parse_all_sheets
from utils.db_utils import (
    add_metadata, ensure_raw_columns, find_loaded_batch,
    load_to_bronze, write_log,
)

CONFIG_PATH = Path(__file__).resolve().parents[1] / "config" / "sources.toml"


def read_catalog(path=CONFIG_PATH):
    '''Đọc danh mục nguồn; trả về dict {mã nguồn: cấu hình}.'''
    with open(path, "rb") as f:
        catalog = tomllib.load(f)
    for code, spec in catalog.items():
        if not spec.get("targets"):
            raise ValueError(f"{code}: chưa khai báo targets trong sources.toml")
    return catalog


def route_sheets(sheets, spec, code):
    '''Gán từng sheet vào bảng raw có đủ required_columns.

    Trả về (danh sách (target, tên sheet, DataFrame), danh sách sheet bỏ qua).
    '''
    routed, skipped = [], []
    for sheet_name, df in sheets.items():
        columns = set(df.columns)
        target = next(
            (t for t in spec["targets"] if set(t["required_columns"]) <= columns),
            None,
        )
        if target is None:
            skipped.append(sheet_name)
        else:
            routed.append((target, sheet_name, df))

    for target in spec["targets"]:
        if target.get("optional"):
            continue
        if not any(t["table"] == target["table"] for t, _, _ in routed):
            raise ValueError(
                f'{code}: không có sheet nào đủ cột cho raw.{target["table"]} '
                f'(cần {target["required_columns"]})'
            )
    return routed, skipped


def load_source(code, spec, fetch, engine, force=False):
    '''Nạp một nguồn. fetch là hàm fetch_source của Google Drive.'''
    batch_id = uuid.uuid4()
    started = time.perf_counter()
    tables = [t["table"] for t in spec["targets"]]
    source_file = spec["file_name"]
    platform = None
    checksum = None
    modified_at = None

    try:
        source = fetch(spec)
        source_file, platform = source["name"], source["platform"]
        modified_at = source["modified_at"]
        checksum = sha256(source["content"]).hexdigest()

        with engine.begin() as conn: # Transaction 1: kiểm tra file có đổi không
            previous = None if force else find_loaded_batch(conn, code, checksum)
            if previous is not None:
                for table in tables:
                    write_log(conn, batch_id, table, source_file, 0, "SKIPPED",
                              round(time.perf_counter() - started, 3),
                              error_message=f"File không đổi so với batch {previous}",
                              source_code=code, source_platform=platform,
                              file_checksum=checksum, source_modified_at=modified_at)
                print(f"  BỎ QUA {code}: file không đổi so với batch {previous} (dùng --force để nạp lại)")
                return {"code": code, "status": "SKIPPED", "rows": 0}

        sheets = parse_all_sheets(source["content"], source_file) # Đọc và phân loại sheet
        routed, skipped = route_sheets(sheets, spec, code)

        per_table = {} 
        with engine.begin() as conn: # Transaction 2: nạp dữ liệu
            for target, sheet_name, df in routed: # Nạp từng sheet
                table = target["table"]
                df = add_metadata(df, source_file, platform, batch_id, sheet_name,
                                  modified_at, checksum)
                added, missing = ensure_raw_columns(conn, table, list(df.columns))
                rows = load_to_bronze(df, table, conn)
                info = per_table.setdefault(table, {                            # Cộng dồn thông tin cho log
                    "rows": 0, "sheets": [], "columns": None, "changes": []})
                info["rows"] += rows
                if sheet_name:
                    info["sheets"].append(sheet_name)
                info["columns"] = ", ".join(c for c in df.columns if not c.startswith("_"))
                if added:
                    info["changes"].append("thêm cột: " + ", ".join(added))
                if missing:
                    info["changes"].append("file thiếu cột: " + ", ".join(missing))

            for table, info in per_table.items(): # Ghi log SUCCESS
                write_log(conn, batch_id, table, source_file, info["rows"], "SUCCESS",
                          round(time.perf_counter() - started, 3),
                          source_code=code, source_platform=platform,
                          source_sheets=", ".join(info["sheets"]) or None,
                          file_checksum=checksum, source_modified_at=modified_at,
                          column_list=info["columns"],
                          schema_change="; ".join(info["changes"]) or None)

        total = sum(info["rows"] for info in per_table.values()) # In kết quả
        detail = ", ".join(f'raw.{t}: {i["rows"]}' for t, i in per_table.items())
        note = f" | bỏ qua sheet: {', '.join(skipped)}" if skipped else ""
        print(f"  OK {code}: {detail}{note}")
        return {"code": code, "status": "SUCCESS", "rows": total}

    except Exception as error: # Transaction 3: khi có lỗi
        print(f"  LỖI {code}: {error}")
        try:
            with engine.begin() as conn:
                for table in tables:
                    write_log(conn, batch_id, table, source_file, 0, "FAILED",
                              round(time.perf_counter() - started, 3),
                              error_message=str(error)[:2000], source_code=code,
                              source_platform=platform or "unknown",
                              file_checksum=checksum, source_modified_at=modified_at)
        except Exception as log_error:
            print(f"  Không ghi được FAILED log: {log_error}")
        return {"code": code, "status": "FAILED", "rows": 0, "error": str(error)}

