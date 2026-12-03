from io import BytesIO
from pathlib import Path
import pandas as pd

EXCEL_SUFFIXES = {".xlsx", ".xlsm", ".xlsb"}


def parse_file(content, file_name, sheet_name=0, header=0,
               sep=",", encoding="utf-8-sig"):
    '''Đọc CSV và Excel thành DataFrame, mọi cột giữ dạng text (dtype=str).'''
    suffix = Path(file_name).suffix.lower()
    buffer = BytesIO(content)
    if suffix == ".csv":
        return pd.read_csv(
            buffer, sep=sep, encoding=encoding, header=header,
            dtype=str, keep_default_na=False, # keep_default_na=False: ô trống giữ là chuỗi rỗng, Bronze lưu đúng dữ liệu gốc
        )
    if suffix in EXCEL_SUFFIXES:
        engine = "pyxlsb" if suffix == ".xlsb" else "openpyxl"
        return pd.read_excel(
            buffer, sheet_name=sheet_name, header=header,
            engine=engine, dtype=str, keep_default_na=False,
        )
    raise ValueError(f"Chưa hỗ trợ định dạng: {suffix}")


def parse_all_sheets(content, file_name):
    '''
    Đọc mọi sheet của file.

    Trả về dict {tên sheet: DataFrame}. File CSV chỉ có một "sheet",
    được đặt tên rỗng "" để code phía sau xử lý chung một kiểu.
    '''
    suffix = Path(file_name).suffix.lower()
    if suffix == ".csv":
        return {"": parse_file(content, file_name)}
    if suffix in EXCEL_SUFFIXES:
        # sheet_name=None: pandas đọc tất cả sheet thành dict.
        return parse_file(content, file_name, sheet_name=None)
    raise ValueError(f"Chưa hỗ trợ định dạng: {suffix}")
