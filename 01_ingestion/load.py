"""
Nạp dữ liệu từ Google Drive vào tầng Bronze (schema raw) theo config/sources.toml.
"""
from pathlib import Path
import argparse
import sys

INGESTION = Path(__file__).resolve().parent
sys.path.insert(0, str(INGESTION))

from loaders.ELT_bronze import read_catalog, load_source 
from utils.db_utils import get_engine 

def main(argv=None):
    parser = argparse.ArgumentParser(description="Nạp nguồn vào schema raw")
    parser.add_argument("codes", nargs="*", help="Mã nguồn, ví dụ SRC01 SRC03")
    parser.add_argument("--all", action="store_true", help="Nạp toàn bộ nguồn trong danh mục")
    parser.add_argument("--force", action="store_true", help="Nạp lại cả khi file không đổi")
    args = parser.parse_args(argv)

    catalog = read_catalog()
    codes = list(catalog) if args.all else [c.upper() for c in args.codes]
    if not codes:
        parser.error("Cần ghi mã nguồn (VD: SRC03) hoặc dùng --all")
    unknown = [c for c in codes if c not in catalog]
    if unknown:
        parser.error(f"Không có trong sources.toml: {', '.join(unknown)}")

    from connectors.check_connection_gdrive import fetch_source

    engine = get_engine()
    print(f"Nạp {len(codes)} nguồn: {', '.join(codes)}")
    results = [load_source(code, catalog[code], fetch_source, engine, force=args.force)
               for code in codes]

    failed = [r["code"] for r in results if r["status"] == "FAILED"]
    loaded = sum(r["rows"] for r in results)
    print(f"Tổng cộng: {loaded} dòng đã nạp; "
          f"{sum(r['status'] == 'SKIPPED' for r in results)} nguồn bỏ qua; "
          f"{len(failed)} nguồn lỗi{': ' + ', '.join(failed) if failed else ''}")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
