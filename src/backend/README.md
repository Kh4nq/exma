# ExMa Backend (FastAPI + PostgreSQL) — BE1

Khung nền tảng Backend tuân thủ hợp đồng kỹ thuật [HD01](../../docs/tasks/HD01.md)–[HD07](../../docs/tasks/HD07.md) và đặc tả dữ liệu tại [Template 2 Report](../../docs/reports/template2/submission/report.md).

## 1. Cấu trúc thư mục

```text
src/backend/
├── alembic/
│   ├── env.py
│   ├── script.py.mako
│   └── versions/
│       └── 0001_initial_schema.py
├── app/
│   ├── core/
│   │   └── envelope.py       # Chuẩn response {data, meta} & {error}
│   ├── config.py             # Đọc biến môi trường từ .env
│   ├── database.py           # SQLAlchemy engine & session dependency
│   ├── main.py               # FastAPI app, middleware request_id & /api/v1/health
│   ├── models.py             # ORM 5 nhóm bảng PostgreSQL
│   └── seed.py               # Dữ liệu mẫu chuẩn HD01 Mục 7
├── .env.example              # Cấu hình mẫu (commit lên Git)
├── alembic.ini
├── Dockerfile
├── docker-compose.yml
└── requirements.txt
```

## 2. Hướng dẫn khởi động & kiểm thử (BE1)

### Bước 1: Tạo file cấu hình `.env`
```powershell
cd src/backend
Copy-Item .env.example .env
```

### Bước 2: Khởi động PostgreSQL và FastAPI bằng Docker Compose
```powershell
docker compose up -d --build
```

### Bước 3: Chạy Alembic migration & nạp dữ liệu mẫu
```powershell
docker compose exec web alembic upgrade head
docker compose exec web python -m app.seed
```

### Bước 4: Kiểm tra Health Check
Mở trình duyệt hoặc gọi:
```powershell
curl http://localhost:8000/api/v1/health
```
Kết quả kỳ vọng:
```json
{
  "data": {
    "status": "ok",
    "database": "up",
    "env": "development",
    "version": "0.1.0"
  },
  "meta": {
    "request_id": "req_...",
    "server_time": "2026-11-27T..."
  }
}
```

### Bước 5: Kiểm tra dựng lại DB thử từ đầu (Downgrade -> Upgrade)
```powershell
docker compose exec web alembic downgrade base
docker compose exec web alembic upgrade head
docker compose exec web python -m app.seed
```

---

## 3. Sơ đồ ERD tổng hợp PostgreSQL (5 nhóm bảng)

```mermaid
erDiagram
    users ||--o{ email_challenges : "receives"
    users ||--o{ groups : "owns"
    users ||--o{ group_members : "joins"
    groups ||--o{ group_members : "has"
    groups ||--o{ group_invitations : "issues"
    users ||--o{ group_invitations : "invites_or_receives"

    users ||--o{ bills : "owns_pays"
    groups ||--o{ bills : "scopes"
    bills ||--o{ bill_items : "contains"
    bill_items ||--o{ item_allocations : "splits_to"
    users ||--o{ item_allocations : "consumes"
    bills ||--o{ claim_requests : "opens"
    claim_requests ||--o{ claim_submissions : "collects"
    users ||--o{ claim_submissions : "submits"

    bills ||--o{ obligation_ledger : "generates"
    users ||--o{ obligation_ledger : "owes_or_receives"

    settlement_batches ||--o{ settlement_batch_sources : "reserves"
    obligation_ledger ||--o{ settlement_batch_sources : "reserved_in"
    settlement_batches ||--o{ transfer_items : "proposes"
    transfer_items ||--o{ transfer_source_allocations : "covers"
    obligation_ledger ||--o{ transfer_source_allocations : "allocated_to"
    transfer_items ||--o| payment_receipts : "confirmed_by"

    users ||--o| payment_profiles : "configures"
    users ||--o{ notifications : "notified"
    users ||--o{ idempotency_records : "executes"
```

### Quy ước kiểu dữ liệu bắt buộc (`HD01`)
* **Định danh (`id`):** `VARCHAR(36) COLLATE "C"` (UUIDv7 chữ thường) để sắp xếp đồng dư nhất quán với Dart `compareTo`.
* **Tiền tệ (`*_vnd`):** `BIGINT` (số nguyên VND, cấm `float`/`double`).
* **Số lượng (`quantity`):** `NUMERIC(12, 4)` dương.
* **Ngày mua (`purchase_date`):** `DATE`; **Thời điểm (`*_at`):** `TIMESTAMPTZ` UTC.
* **Phiên bản:** `version` tăng mọi lần ghi; `content_version` trên `bills` chỉ tăng khi đổi dòng tính tiền hoặc `scope`/`group_id`.
