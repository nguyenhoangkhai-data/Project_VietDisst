"""Chạy toàn bộ pipeline VietDist theo đúng thứ tự phụ thuộc.

    init   → tạo database (nếu chưa có), schema raw/staging/dwh, bảng raw.ingest_log và raw.pipeline_run
    bronze → nạp 10 nguồn vào raw (bỏ qua file không đổi)
    silver → làm sạch, ép kiểu vào staging
    gold   → dim, fact, bridge, mart và hai hàm point-in-time trong dwh
    serving → 15 view dwh.v_* cho Power BI

Cách dùng (từ thư mục gốc project):
    python run_pipeline.py                      # chạy tất cả, đọc nguồn từ Google Drive
    python run_pipeline.py --from silver        # bỏ qua init và bronze
    python run_pipeline.py --only gold          # chỉ chạy một bước
    python run_pipeline.py --force-load         # nạp lại raw kể cả khi file không đổi

Mỗi lần chạy ghi một dòng vào raw.pipeline_run (SUCCESS hoặc FAILED kèm bước lỗi).
"""
from datetime import datetime, timezone
from pathlib import Path
import argparse
import os
import subprocess
import sys
import time

from sqlalchemy import text

ROOT = Path(__file__).resolve().parent
SQL = ROOT / "02_sql_analytics"
sys.path.insert(0, str(ROOT / "01_ingestion"))

from utils.db_utils import get_engine, run_sql_file  # noqa: E402

# Khi output được ghi ra file, Windows mặc định dùng bảng mã cp1258, không in được "▶" và
# một số chữ tiếng Việt. Ép UTF-8 cho tiến trình này và các script con.
# line_buffering: in ngay từng dòng, để log giữ đúng thứ tự với output của script con.
sys.stdout.reconfigure(encoding="utf-8", line_buffering=True)
sys.stderr.reconfigure(encoding="utf-8", line_buffering=True)
CHILD_ENV = {**os.environ, "PYTHONIOENCODING": "utf-8"}

STEPS = ["init", "bronze", "silver", "gold", "serving"]

SILVER_FILES = [
    "ELT_staging/00_staging_setup.sql",
    "ELT_staging/stg_sales_transactions.sql",
    "ELT_staging/stg_sales_targets_versioned.sql",
    "ELT_staging/stg_customer_master.sql",
    "ELT_staging/stg_product_master.sql",
    "ELT_staging/stg_distributor_orders.sql",
    "ELT_staging/stg_distributor_master.sql",
    "ELT_staging/stg_employee_master.sql",
    "ELT_staging/stg_employee_change_log.sql",
    "ELT_staging/stg_territory_mapping.sql",
    "ELT_staging/stg_return_transactions.sql",
    "ELT_staging/stg_promotion_program.sql",
    "ELT_staging/stg_promotion_products.sql",
]

# Thứ tự Gold: dim trước, rồi bridge, fact, cuối cùng là mart.
GOLD_FILES = [
    "ELT_dwh/dim_date.sql",
    "ELT_dwh/dim_products.sql",
    "ELT_dwh/dim_employees.sql",
    "ELT_dwh/dim_customers.sql",
    "ELT_dwh/dim_distributors.sql",
    "ELT_dwh/dim_promotions.sql",
    "ELT_dwh/bridge_promotion_product.sql",
    "ELT_dwh/bridge_customer_employee.sql",
    "ELT_dwh/fact_sales.sql",
    "ELT_dwh/fact_returns.sql",
    "ELT_dwh/fact_targets.sql",
    "ELT_dwh/fact_distributor_orders.sql",
    "ELT_dwh/mart_sales_vs_target.sql",
    "ELT_dwh/mart_distributor_performance.sql",
    "ELT_dwh/mart_promotion_effect.sql",
    "ELT_dwh/point_in_time.sql",
]

SERVING_FILES = ["ELT_dwh/serving_views.sql"]  # view dwh.v_* cho Power BI


def run_python(script, *args):
    cmd = [sys.executable, str(ROOT / script), *args]
    result = subprocess.run(cmd, cwd=ROOT, env=CHILD_ENV)
    if result.returncode != 0:
        raise SystemExit(f"Bước dừng lại vì {script} báo lỗi (mã {result.returncode}).")


def run_sql_files(files):
    engine = get_engine()
    for name in files:
        started = time.perf_counter()
        try:
            run_sql_file(engine, SQL / name)
        except Exception as error:
            raise SystemExit(f"  LỖI {name}:\n{error}") from None
        print(f"  OK  {name} ({time.perf_counter() - started:.1f}s)")
    engine.dispose()


def record_run(started_at, duration, status, steps, failed_step=None, error=None):
    '''Ghi một dòng vào raw.pipeline_run. Lỗi khi ghi chỉ in cảnh báo, không che lỗi chính.'''
    try:
        engine = get_engine()
        with engine.begin() as conn:
            conn.execute(text("""
                INSERT INTO raw.pipeline_run
                    (started_at, duration_sec, status, steps, failed_step, error_message)
                VALUES (:started_at, :duration, :status, :steps, :failed_step, :error)
            """), {"started_at": started_at, "duration": round(duration, 3),
                   "status": status, "steps": ", ".join(steps),
                   "failed_step": failed_step, "error": error[:2000] if error else None})
        engine.dispose()
    except Exception as log_error:
        print(f"  Không ghi được raw.pipeline_run (chạy bước init để tạo bảng): {log_error}")


def main(argv=None):
    parser = argparse.ArgumentParser(description="Chạy pipeline VietDist")
    parser.add_argument("--from", dest="start", choices=STEPS, default="init")
    parser.add_argument("--only", choices=STEPS)
    parser.add_argument("--force-load", action="store_true")
    args = parser.parse_args(argv)

    steps = [args.only] if args.only else STEPS[STEPS.index(args.start):]
    started_at = datetime.now(timezone.utc)
    started = time.perf_counter()
    step = None
    try:
        for step in steps:
            print(f"\n▶ {step.upper()}")
            if step == "init":
                run_python("00_setup/create_database.py")
            elif step == "bronze":
                extra = ["--all"]
                if args.force_load:
                    extra.append("--force")
                run_python("01_ingestion/load.py", *extra)
            elif step == "silver":
                run_sql_files(SILVER_FILES)
            elif step == "gold":
                run_sql_files(GOLD_FILES)
            elif step == "serving":
                run_sql_files(SERVING_FILES)
    except (Exception, SystemExit, KeyboardInterrupt) as error:
        record_run(started_at, time.perf_counter() - started, "FAILED", steps,
                   failed_step=step, error=str(error) or type(error).__name__)
        raise
    record_run(started_at, time.perf_counter() - started, "SUCCESS", steps)
    print(f"\nHoàn tất {', '.join(steps)} trong {time.perf_counter() - started:.0f}s.")


if __name__ == "__main__":
    main()
