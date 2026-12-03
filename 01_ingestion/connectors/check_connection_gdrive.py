from datetime import datetime
from io import BytesIO
from pathlib import Path
import os
from dotenv import load_dotenv
from google.oauth2 import service_account
from googleapiclient.discovery import build
from googleapiclient.http import MediaIoBaseDownload

ROOT = Path(__file__).resolve().parents[2]
load_dotenv(ROOT / ".env")

PLATFORM = "google_drive"

# Số lần thử lại khi Drive lỗi tạm thời (mất mạng, 5xx, 429). Thư viện tự chờ tăng dần giữa các lần.
RETRIES = 3


def get_service():
    '''Tạo đối tượng kết nối Google Drive'''
    key_path = Path(os.environ["GOOGLE_SERVICE_ACCOUNT_JSON"])
    if not key_path.is_absolute():
        key_path = ROOT / key_path
    creds = service_account.Credentials.from_service_account_file(
        str(key_path),
        scopes=["https://www.googleapis.com/auth/drive.readonly"],
    )
    return build("drive", "v3", credentials=creds, cache_discovery=False)


def list_files_in_folder(folder_id):
    '''Lấy danh sách các mục trong thư mục.'''
    service = get_service()
    files = []
    page_token = None
    while True:
        result = service.files().list(
            q=f"'{folder_id}' in parents and trashed = false",
            fields="nextPageToken, files(id, name, mimeType, modifiedTime)",
            pageSize=1000,
            pageToken=page_token,
            supportsAllDrives=True,
            includeItemsFromAllDrives=True,
        ).execute(num_retries=RETRIES)
        files.extend(result.get("files", []))
        page_token = result.get("nextPageToken")
        if not page_token:
            return files


def get_file_metadata(file_id):
    '''Lấy tên, loại, thời điểm sửa gần nhất và trạng thái thùng rác của một file.'''
    service = get_service()
    return service.files().get(
        fileId=file_id,
        fields="id,name,mimeType,modifiedTime,trashed,capabilities(canDownload)",
        supportsAllDrives=True,
    ).execute(num_retries=RETRIES)


def download_file_as_bytes(file_id):
    '''Lấy nội dung file vào bộ nhớ, không lưu xuống máy.'''
    service = get_service()
    meta = get_file_metadata(file_id)
    if meta["mimeType"].startswith("application/vnd.google-apps."):
        raise ValueError("File Google-native cần export hoặc API riêng")
    if not meta.get("capabilities", {}).get("canDownload", False):
        raise PermissionError("Tài khoản hiện tại không được tải nội dung file")

    request = service.files().get_media(fileId=file_id, supportsAllDrives=True)
    buffer = BytesIO()
    downloader = MediaIoBaseDownload(buffer, request)
    done = False
    while not done:
        _, done = downloader.next_chunk(num_retries=RETRIES)
    return buffer.getvalue()


def _parse_drive_time(value):
    # Drive trả về dạng 2024-03-01T08:15:30.123Z
    if not value:
        return None
    return datetime.fromisoformat(value.replace("Z", "+00:00"))


def fetch_source(spec):
    '''Tải một nguồn theo danh mục sources.toml.

    Ưu tiên ID file trong .env (biến env_file_id). Nếu chưa khai báo ID,
    tìm file theo tên trong thư mục GDRIVE_FOLDER_ID.

    Báo lỗi thay vì âm thầm đọc file cũ khi:
      - file theo ID đã nằm trong thùng rác (Drive vẫn cho tải file trong thùng rác theo ID);
      - thư mục có file cùng tên nhưng khác ID (upload bản mới thành file mới, hoặc chọn "Keep both").
    '''
    env_name = spec.get("env_file_id", "")
    file_id = os.environ.get(env_name, "").strip()
    files = list_files_in_folder(os.environ["GDRIVE_FOLDER_ID"])
    matches = [f for f in files if f["name"] == spec["file_name"]]

    if file_id:
        others = [f for f in matches if f["id"] != file_id]
        if others:
            raise ValueError(
                f'Thư mục Drive có {len(others)} file {spec["file_name"]} khác ID trong {env_name} '
                f'(sửa lúc {", ".join(f["modifiedTime"][:16] for f in others)}). '
                f'Có thể file đã được upload lại thành file mới: kiểm tra Drive rồi cập nhật {env_name} trong .env.'
            )
    else:
        if not matches:
            raise FileNotFoundError(
                f'Không thấy {spec["file_name"]} trong thư mục Drive '
                f'và chưa khai báo {env_name} trong .env'
            )
        if len(matches) > 1:
            raise ValueError(
                f'Thư mục Drive có {len(matches)} file cùng tên {spec["file_name"]}; '
                f'xóa bớt hoặc khai báo {env_name} trong .env'
            )
        file_id = matches[0]["id"]

    meta = get_file_metadata(file_id)
    if meta.get("trashed"):
        raise ValueError(
            f'File {meta["name"]} theo {env_name} đang nằm trong thùng rác Drive. '
            f'Khôi phục file hoặc cập nhật {env_name} sang ID file mới.'
        )
    return {
        "name": meta["name"],
        "content": download_file_as_bytes(file_id),
        "modified_at": _parse_drive_time(meta.get("modifiedTime")),
        "platform": PLATFORM,
    }


if __name__ == "__main__":
    folder_id = os.environ["GDRIVE_FOLDER_ID"]
    files = list_files_in_folder(folder_id)
    print(f"Drive API phản hồi thành công. Tìm thấy {len(files)} mục.")
    for file in files:
        print(f"Name: {file['name']} | ID: {file['id']}")