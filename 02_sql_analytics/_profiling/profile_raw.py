"""Profiling dữ liệu đã nạp vào tầng Bronze (đọc batch mới nhất của raw.*).

Cách dùng (chạy từ thư mục gốc project):
    python 02_sql_analytics/_profiling/profile_raw.py SRC03
    python 02_sql_analytics/_profiling/profile_raw.py --all
    python 02_sql_analytics/_profiling/profile_raw.py --all --markdown docs/profiling_latest.md
"""
from pathlib import Path
import argparse
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "01_ingestion"))

from loaders.ELT_bronze import read_catalog  # noqa: E402
from utils.profiling_utils import (  # noqa: E402
    build_column_profile, key_duplicates, read_latest_batch,
)


def profile_table(code, target):
    table = target["table"]
    batch_id, df = read_latest_batch(table)
    column_profile = build_column_profile(df)
    dup_rows = int(df.duplicated().sum())
    keys = key_duplicates(df, target["key_columns"])
    print(f"\n=== {code} · raw.{table} · batch {batch_id}")
    print("Số dòng, số cột:", df.shape)
    print(column_profile.to_string())
    print("Số dòng dư trùng toàn bộ nội dung:", dup_rows)
    print(f"Trùng khóa {target['key_columns']}: {keys['duplicate_groups']} nhóm, "
          f"{keys['extra_rows']} dòng dư")
    return {
        "code": code, "table": table, "batch_id": str(batch_id),
        "shape": df.shape, "profile": column_profile,
        "dup_rows": dup_rows, "keys": target["key_columns"], **keys,
    }


def to_markdown(results):
    lines = ["# Kết quả profiling tầng Bronze (batch mới nhất)", ""]
    for r in results:
        lines += [
            f"## {r['code']} · `raw.{r['table']}`", "",
            f"- Batch: `{r['batch_id']}` · {r['shape'][0]} dòng × {r['shape'][1]} cột",
            f"- Dòng trùng toàn bộ nội dung: {r['dup_rows']}",
            f"- Trùng khóa `{', '.join(r['keys'])}`: {r['duplicate_groups']} nhóm, "
            f"{r['extra_rows']} dòng dư", "",
            "| Cột | NULL | Rỗng | Khoảng trắng | Thiếu (%) | Giá trị khác nhau |",
            "| --- | ---: | ---: | ---: | ---: | ---: |",
        ]
        for col, row in r["profile"].iterrows():
            lines.append(
                f"| `{col}` | {row.null_rows} | {row.empty_rows} | {row.space_rows} | "
                f"{row.missing_pct:.2f} | {row.distinct_nonmissing} |"
            )
        lines.append("")
    return "\n".join(lines)


def main(argv=None):
    parser = argparse.ArgumentParser(description="Profiling các bảng raw")
    parser.add_argument("codes", nargs="*", help="Mã nguồn, ví dụ SRC03")
    parser.add_argument("--all", action="store_true")
    parser.add_argument("--markdown", help="Ghi kết quả ra file Markdown")
    args = parser.parse_args(argv)

    catalog = read_catalog()
    codes = list(catalog) if args.all else [c.upper() for c in args.codes]
    if not codes:
        parser.error("Cần ghi mã nguồn hoặc dùng --all")

    results = []
    for code in codes:
        for target in catalog[code]["targets"]:
            try:
                results.append(profile_table(code, target))
            except LookupError as error:
                print(f"\n=== {code}: {error}")

    if args.markdown:
        out = Path(args.markdown)
        out = out if out.is_absolute() else ROOT / out
        out.write_text(to_markdown(results), encoding="utf-8")
        print(f"\nĐã ghi {out}")


if __name__ == "__main__":
    main()
