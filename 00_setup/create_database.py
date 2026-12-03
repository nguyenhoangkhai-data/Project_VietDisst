from pathlib import Path
import os
import sys

from dotenv import load_dotenv
from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL

ROOT = Path(__file__).resolve().parents[1]
load_dotenv(ROOT / ".env")
sys.path.insert(0, str(ROOT / "01_ingestion"))


from utils.db_utils import get_engine, run_sql_file # noqa: E402


def create_database_if_missing():
    db_name = os.environ["DB_NAME"]
    '''Kết nối vào database bảo trì "postgres" để chạy CREATE DATABASE'''
    url = URL.create(
        "postgresql+psycopg2",
        username=os.environ["DB_USER"],
        password=os.environ["DB_PASSWORD"],
        host=os.environ["DB_HOST"],
        port=int(os.environ["DB_PORT"]),
        database="postgres",
    )
    engine = create_engine(url, isolation_level="AUTOCOMMIT")
    with engine.connect() as conn:
        exists = conn.execute(
            text("SELECT 1 FROM pg_database WHERE datname = :name"), {"name": db_name}
        ).scalar()
        if exists:
            print(f"Database {db_name} đã có.")
        else:
            safe_name = db_name.replace('"', '""')
            conn.execute(text(f'CREATE DATABASE "{safe_name}"'))
            print(f"Đã tạo database {db_name}.")
    engine.dispose()


if __name__ == "__main__":
    create_database_if_missing()
    run_sql_file(get_engine(), ROOT / "00_setup" / "init_db.sql")
    print("Đã tạo schema raw, staging, dwh và bảng raw.ingest_log, raw.pipeline_run.")
