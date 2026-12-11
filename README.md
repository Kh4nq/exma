# ExMa

**Personal and Collaborative Expense Management System** (`CSC13002 — Nhóm 08`)

Hệ thống quản lý chi tiêu cá nhân, nhóm và tách hóa đơn theo từng mặt hàng gồm ứng dụng Flutter đa nền tảng (Android / Web + OCR on-device ML Kit & OpenCV) và Backend FastAPI + PostgreSQL 16.

## Cấu trúc thư mục

- `src/mobile_app`: Ứng dụng Flutter (`android/`, `web/`, `lib/`, `test/`). Xem thêm [ánh xạ màn hình](src/mobile_app/docs/screen-map.md).
- `src/backend`: Backend FastAPI + SQLAlchemy + Alembic (`0001`–`0005`), scripts sao lưu/nạp dữ liệu mẫu và bộ test `pytest`.
- `docs/tasks`: Bộ hợp đồng kỹ thuật (`HD01.md`–`HD07.md`), kế hoạch công việc (`template3-work-packages.md`) và ghi chú bàn giao.
- `docs/reports`: Báo cáo các đợt Template 0, 1, 2, 3 (`submission/` và `draft/`).
- `docs/ai_logs`: Nhật ký sử dụng AI theo từng đợt.
- `docs/git_history`: Thống kê đóng góp Git và các biên bản kiểm chứng (`be_pytest_verification.md`, `fe_widget_verification.md`, `ai_benchmark_verification.md`, `e2e_demo_verification.md`).

## Khởi chạy Backend (Docker PostgreSQL 16 + FastAPI)

```bash
cd src/backend
cp .env.example .env
# Với demo local: đặt APP_ENV=development và DEMO_FIXED_OTP=123456 trong .env
docker compose up -d --build
docker compose exec -T web python scripts/reset_demo_seed.py --reset
```

Kiểm thử Backend:

```bash
cd src/backend
ruff check .
docker compose exec -T web env APP_ENV=test DEMO_FIXED_OTP= pytest -v
```

## Khởi chạy Mobile App (Flutter)

```bash
cd src/mobile_app
flutter pub get
flutter analyze --no-pub
flutter test --no-pub
```

Chạy thử nhanh ở chế độ Demo Mock (không cần Backend):

```bash
flutter run --dart-define=EXMA_DEMO_MOCK=true
```

Chạy kết nối Backend thật & đóng gói Release APK (dùng `adb reverse tcp:8000 tcp:8000` khi demo qua cáp USB Android):

```bash
adb reverse tcp:8000 tcp:8000
flutter run
flutter build apk --release
```

## Xuất PDF báo cáo Markdown

Công cụ render dùng chung (yêu cầu `paper: A4`, tự kiểm tra tràn bảng/lề):

```powershell
powershell -ExecutionPolicy Bypass -File tools/docs/setup.ps1
.\.venv-docs\Scripts\python.exe tools/docs/render.py tools/docs/examples/requirements.md
```

Xem chi tiết tại [hướng dẫn xuất PDF](docs/rendering.md). Đầu ra mặc định được ghi vào `build/docs/`.
