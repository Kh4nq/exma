**NMCNPM - ExMa - 8**

**MỤC LỤC**

**[Các nội dung chính](#các-nội-dung-chính)**

1. **[Bảng đánh giá thành viên
](#1-bảng-đánh-giá-thành-viên)**

**[2. Phát biểu bài toán sơ lược](#2-phát-biểu-bài-toán-sơ-lược)**

**[3. Giải pháp đề xuất](#3-giải-pháp-đề-xuất)**
- [3.1 Phần mềm](#31-phần-mềm)
  * [3.1.1 Danh sách các nhóm chức năng cốt lõi](#311-danh-sách-các-nhóm-chức-năng-cốt-lõi)
  * [3.1.2 Quy tắc nghiệp vụ chính](#312-quy-tắc-nghiệp-vụ-chính)
  * [3.1.3 Kiến trúc tổng thể phần mềm](#313-kiến-trúc-tổng-thể-phần-mềm)
- [3.2 Phần cứng và môi trường triển khai](#32-phần-cứng-và-môi-trường-triển-khai)

**[4. Kế hoạch phát triển](#4-kế-hoạch-phát-triển)**
- [4.1 Phân tích yêu cầu (Tuần 1)](#41-phân-tích-yêu-cầu)
- [4.2 Thiết kế hệ thống (Tuần 1–2)](#42-thiết-kế-hệ-thống)
- [4.3 Cài đặt phần mềm (Tuần 2–7)](#43-cài-đặt-phần-mềm)
- [4.4 Kiểm thử phần mềm & CI/CD (Tuần 5–8)](#44-kiểm-thử-phần-mềm--cicd)
- [4.5 Triển khai & Bảo trì (Tuần 7–8)](#45-triển-khai--bảo-trì)

**[5. Kế hoạch nhân sự, SDLC & Chi phí](#5-kế-hoạch-nhân-sự-sdlc--chi-phí)**
- [5.1 Nguyên tắc phân công theo SDLC](#51-nguyên-tắc-phân-công-theo-sdlc)
- [5.2 Ma trận trách nhiệm SDLC của từng thành viên](#52-ma-trận-trách-nhiệm-sdlc-của-từng-thành-viên)
- [5.3 Phân công chi tiết theo Module chức năng](#53-phân-công-chi-tiết-theo-module-chức-năng)
- [5.4 Kế hoạch chi phí phát triển và vận hành](#54-kế-hoạch-chi-phí-phát-triển-và-vận-hành)

**[6. Quản trị dự án & Cam kết minh bạch AI](#6-quản-trị-dự-án--cam-kết-minh-bạch-ai)**

**[7. Phiếu rà soát và đóng góp cá nhân - Nguyễn Lê Minh Quân](#7-phiếu-rà-soát-và-đóng-góp-cá-nhân---nguyễn-lê-minh-quân)**

---

# **Project Proposal**

# **Các nội dung chính** {#các-nội-dung-chính}

Tài liệu này trình bày kế hoạch triển khai dự án ExMa (Expenditure Management) với các nội dung chính:
- Đề xuất phương án xây dựng ứng dụng quản lý chi tiêu cá nhân và nhóm ExMa.
- Xác định bài toán và gói gọn phạm vi trong 4 nhóm chức năng chính để tập trung giải quyết sâu phần nghiệp vụ và kỹ thuật.
- Phân công công việc cho từng thành viên xuyên suốt quy trình phát triển phần mềm (SDLC).
- Trình bày kiến trúc kỹ thuật, kế hoạch kiểm thử tự động, thiết lập CI/CD và ước tính chi phí thực hiện.

---

# 1. **Bảng đánh giá thành viên** {#1-bảng-đánh-giá-thành-viên}

| MSSV | Họ Tên | Vai trò chính & Module phụ trách SDLC | % đóng góp | Chữ ký |
| :--- | :--- | :--- | :--- | :--- |
| 24120063 | Nguyễn Quốc Huy | Module 2: Hóa đơn & OCR On-device; Phụ trách giao diện Flutter | 100% | |
| 24120189 | Nguyễn Phước Khang | Module 1: Xác thực & Hồ sơ người dùng; Phụ trách Backend & DB | 100% | |
| 24120219 | Nguyễn Lê Minh Quân | Module 4: Quyết toán nợ & Tối ưu chuyển khoản; Phụ trách CI/CD & Test tự động | 100% | |
| 24120234 | Võ Đình Trường | Module 3: Chi tiêu nhóm & Phân bổ thụ hưởng; Phụ trách quản lý Jira & Tài liệu | 100% | |

---

# 2. **Phát biểu bài toán sơ lược** {#2-phát-biểu-bài-toán-sơ-lược}

**Bối cảnh thực tế.** Trong chi tiêu hàng ngày, người dùng cá nhân thường khó nhớ chính xác mình đã mua những món gì, giá từng món bao nhiêu hay mua ở đâu nếu không giữ lại hóa đơn giấy. Vấn đề càng rối hơn khi sinh hoạt theo nhóm (như đi du lịch chung, ở trọ ghép, đi ăn nhóm): thường một người sẽ đứng ra trả tiền trước cho cả hóa đơn, nhưng trong đó mỗi người lại dùng các món khác nhau. Cách làm quen thuộc là nhắn tin vào nhóm chat hoặc nhập tay vào bảng Excel, nhưng cách này tốn thời gian, dễ tính nhầm hoặc sót khoản thu chi. Hơn nữa, khi trong nhóm có nhiều hóa đơn do nhiều người khác nhau ứng tiền trước, việc từng cặp tự trả nợ qua lại sẽ đẻ ra rất nhiều giao dịch chuyển khoản lẻ tẻ.

**Mục tiêu của ExMa.** ExMa là ứng dụng di động viết bằng Flutter, kết nối với Backend REST API (dùng FastAPI và PostgreSQL), tập trung giải quyết 4 vấn đề chính:
1. **Quản lý chi tiêu cá nhân:** Lưu hóa đơn chi tiết đến từng mặt hàng, hỗ trợ tìm lại lịch sử mua sắm và tra cứu giá cũ của sản phẩm.
2. **Chia tiền nhóm theo từng món:** Cho phép đưa hóa đơn vào nhóm, tích chọn chính xác ai dùng món nào và có bước xác nhận rõ ràng giữa các thành viên.
3. **Tự động đọc hóa đơn & Rút gọn số lần chuyển khoản:** Dùng OCR chạy trực tiếp trên điện thoại để quét thông tin từ ảnh chụp hóa đơn; đồng thời áp dụng thuật toán rút gọn nợ (Debt Simplification) để bù trừ các khoản nợ chéo, giúp cả nhóm chuyển khoản ít lần nhất có thể.
4. **Đảm bảo quyền riêng tư:** Việc nhận diện chữ trên hóa đơn được xử lý ngay trên thiết bị (On-device AI) thay vì gửi ảnh gốc lên server bên thứ ba, giúp hạn chế lộ thông tin chi tiêu cá nhân.

*Lưu ý về phạm vi:* ExMa chỉ đóng vai trò ghi nhận, tính toán và rút gọn công nợ, **không phải là ví điện tử hay cổng thanh toán trung gian**. Ứng dụng không giữ tiền và không liên kết trực tiếp với tài khoản ngân hàng của người dùng, mà chỉ tạo mã VietQR chứa sẵn số tiền và nội dung để người dùng tự mở app ngân hàng quét mã chuyển khoản.

**Môi trường hoạt động và ràng buộc triển khai.**
- **Ứng dụng di động:** Viết bằng Flutter/Dart cho hệ điều hành Android (có hỗ trợ chế độ dùng thử không cần đăng nhập, lưu dữ liệu cục bộ bằng SQLite/SharedPreferences).
- **Xử lý AI trên thiết bị:** Dùng thư viện Google ML Kit Text Recognition chạy offline trên điện thoại để đọc chữ từ ảnh hóa đơn.
- **Hệ thống Backend:** RESTful API viết bằng Python (FastAPI), dùng cơ sở dữ liệu PostgreSQL, đóng gói bằng Docker.
- **Thời gian thực hiện:** 8 tuần theo mô hình Agile/Scrum, mục tiêu hoàn thiện bản MVP chạy ổn định các luồng chính.

---

# 3. **Giải pháp đề xuất** {#3-giải-pháp-đề-xuất}

### 3.1 Phần mềm

#### 3.1.1 Danh sách các nhóm chức năng cốt lõi
Theo yêu cầu của môn học là giới hạn phạm vi dưới 5 nhóm chức năng để tập trung làm kỹ phần nghiệp vụ và thuật toán, nhóm chia ExMa thành **4 nhóm chức năng chính**:

```mermaid
flowchart TD
    subgraph ExMa ["HỆ THỐNG QUẢN LÝ CHI TIÊU EXMA"]
        G1["Nhóm 1: Xác thực & Quản lý tài khoản\n(Authentication & Account)"]
        G2["Nhóm 2: Hóa đơn & Xử lý OCR thông minh\n(Expense & Smart Receipt Processing)"]
        G3["Nhóm 3: Chi tiêu nhóm & Phân bổ thụ hưởng\n(Group Expenses & Item Allocation)"]
        G4["Nhóm 4: Quyết toán nợ & Tối ưu chuyển khoản\n(Debt Settlement & Optimization Engine)"]
    end
    G1 --> G2
    G1 --> G3
    G2 --> G3
    G3 --> G4
```

| Mã nhóm | Tên nhóm chức năng | Mô tả chi tiết & User Stories đáp ứng | Độ phức tạp kỹ thuật |
| :--- | :--- | :--- | :--- |
| **G1** | **Xác thực & Quản lý tài khoản (Authentication & Profile)** | • Chế độ khách (Guest Mode): Cho phép dùng thử tính năng ghi chép cá nhân không cần tạo tài khoản, dữ liệu lưu trên máy.<br>• Đăng ký, đăng nhập bằng JWT; đăng xuất tài khoản.<br>• Quản lý hồ sơ cá nhân: Lưu số tài khoản, tên ngân hàng và tạo mã VietQR cá nhân để nhận tiền.<br>• Quên mật khẩu và kiểm tra quyền truy cập dữ liệu. | Trung bình (Xác thực JWT, băm mật khẩu bằng bcrypt, quản lý phiên đăng nhập và phân quyền cơ bản). |
| **G2** | **Quản lý Hóa đơn & OCR thông minh (Expense & OCR)** | • Thêm, sửa, xóa hóa đơn thủ công (tên quán/cửa hàng, ngày mua, danh sách món, số lượng, đơn giá).<br>• Chụp ảnh hóa đơn và đọc chữ trực tiếp trên máy bằng Google ML Kit.<br>• Dùng bộ lọc Rule-based/Regex để tách văn bản thô từ OCR thành từng dòng hàng (Tên món - Số lượng - Thành tiền).<br>• Tự động gợi ý danh mục chi tiêu dựa trên tên món/cửa hàng.<br>• Tìm kiếm lịch sử mua hàng: Hỗ trợ tìm gần đúng (fuzzy search), lọc theo khoảng giá, ngày tháng và xem lại giá cũ. | Rất cao (Xử lý ảnh trên thiết bị, viết regex tách dữ liệu từ hóa đơn có bố cục không đồng nhất, xử lý tìm kiếm tiếng Việt). |
| **G3** | **Chi tiêu nhóm & Phân bổ thụ hưởng (Group Expenses)** | • Tạo và quản lý nhóm chi tiêu (nhóm đi chơi, phòng trọ, ăn uống).<br>• Đưa hóa đơn vào nhóm để các thành viên cùng xem.<br>• Chia tiền theo từng dòng hàng: Một món có thể chia cho một hoặc nhiều người (chia đều hoặc chia theo phần/tỷ lệ).<br>• Luồng xác nhận chi tiêu: Thành viên tự tích nhận phần của mình hoặc chỉnh sửa; người tạo hóa đơn kiểm tra và bấm duyệt (Approval Workflow) trước khi khóa hóa đơn để tính nợ. | Cao (Thiết kế bảng quan hệ nhiều-nhiều, quản lý trạng thái hóa đơn qua nhiều bước, xử lý trường hợp nhiều người cùng cập nhật). |
| **G4** | **Quyết toán nợ & Tối ưu chuyển khoản (Settlement Engine)** | • Tính tổng số tiền mỗi người đang nợ hoặc được nhận dựa trên các hóa đơn đã duyệt trong nhóm.<br>• **Thuật toán rút gọn nợ (Debt Simplification):** Biểu diễn công nợ dưới dạng đồ thị có hướng và tối giản các cạnh để giảm số lần chuyển khoản giữa các thành viên.<br>• Xác nhận thanh toán hai chiều: Người nợ bấm "Đã chuyển", người nhận bấm "Đã nhận tiền" để hoàn tất.<br>• Tạo mã VietQR tự động điền sẵn số tài khoản người nhận, số tiền và nội dung chuyển khoản. | Rất cao (Mô hình hóa đồ thị có hướng, cài đặt thuật toán rút gọn luồng tiền, xử lý làm tròn số tiền lẻ VND để không bị lệch tổng). |

#### 3.1.2 Quy tắc nghiệp vụ chính
1. **Người trả tiền hóa đơn:** Mặc định người tạo hóa đơn là người đã ứng tiền trả trước, nhưng có thể đổi sang thành viên khác trước khi chốt hóa đơn.
2. **Ràng buộc tổng tiền:** Tổng tiền hóa đơn phải khớp với tổng tiền của tất cả các dòng hàng cộng lại. Tương tự, tổng số tiền chia cho các thành viên trong một món phải bằng đúng giá tiền của món đó (cần xử lý phần dư khi chia tiền lẻ VND).
3. **Không tự nợ chính mình:** Nếu người đứng ra trả tiền hóa đơn cũng nằm trong danh sách sử dụng món hàng đó, phần tiền của họ sẽ tự động được trừ ra, không tính vào khoản nợ.
4. **Duyệt phân bổ chi phí (Approval Workflow):** Các khoản chia tiền trong nhóm chỉ được tính vào bảng công nợ chung sau khi chủ hóa đơn đã bấm duyệt.
5. **Tách biệt với giao dịch ngân hàng:** Ứng dụng không tự động trừ tiền hay kiểm tra biến động số dư ngân hàng; trạng thái "Đã thanh toán" hoàn toàn dựa trên thao tác xác nhận của người chuyển và người nhận.

#### 3.1.3 Kiến trúc tổng thể phần mềm
Hệ thống được xây dựng theo mô hình **Client - Server**:

```mermaid
graph TB
    subgraph Client ["Client Layer (Flutter Mobile App)"]
        UI["Presentation Layer (Flutter UI)"]
        LocalDB["Local Storage (SQLite / SharedPreferences)"]
        OCR["On-device ML Kit (Text Recognition)"]
        ApiClient["REST API Client (Dio / Http)"]
    end

    subgraph Server ["Backend Layer (Dockerized FastAPI)"]
        Gateway["API Router & Auth Middleware (JWT)"]
        AuthSvc["Auth & User Service"]
        ExpenseSvc["Expense & Parsing Service"]
        GroupSvc["Group & Allocation Service"]
        SettlementSvc["Settlement & Debt Graph Engine"]
    end

    subgraph Database ["Data Persistence Layer"]
        PG[("PostgreSQL Database")]
    end

    UI --> LocalDB
    UI --> OCR
    UI --> ApiClient
    ApiClient -- HTTPS / JSON --> Gateway
    Gateway --> AuthSvc
    Gateway --> ExpenseSvc
    Gateway --> GroupSvc
    Gateway --> SettlementSvc
    AuthSvc --> PG
    ExpenseSvc --> PG
    GroupSvc --> PG
    SettlementSvc --> PG
```

- **Client Layer (Mobile App):** Viết bằng Flutter cho Android. Tích hợp Google ML Kit để quét và đọc chữ trên hóa đơn ngay tại máy người dùng, đồng thời dùng SQLite/SharedPreferences để lưu dữ liệu khi ở chế độ khách.
- **Server Layer (FastAPI Service):** Cung cấp các RESTful API và tự động sinh tài liệu qua Swagger/OpenAPI. Đảm nhận phần kiểm tra JWT, phân quyền, quản lý trạng thái duyệt hóa đơn và chạy thuật toán rút gọn nợ.
- **Database Layer (PostgreSQL):** Lưu trữ dữ liệu có cấu trúc gồm thông tin người dùng, nhóm, hóa đơn, chi tiết món hàng, phần chia tiền của từng người và lịch sử trả nợ.

### 3.2 Phần cứng và môi trường triển khai
- **Thiết bị người dùng:** Điện thoại Android có camera lấy nét tự động, RAM từ 3GB trở lên, dung lượng trống tối thiểu 150MB.
- **Máy chủ chạy thử nghiệm (Staging / Demo):** Thuê VPS Linux (Ubuntu Server 22.04 LTS), cấu hình khoảng 2 vCPU, 2GB–4GB RAM, 40GB SSD; cài sẵn Docker và Docker Compose để chạy FastAPI cùng PostgreSQL.
- **Môi trường code của nhóm:** Máy tính cá nhân cài Flutter SDK, Android Studio, Python 3.11+, Git, VS Code và dùng điện thoại Android thật để test camera cùng chức năng OCR.

---

# 4. **Kế hoạch phát triển** {#4-kế-hoạch-phát-triển}

Dự án kéo dài trong **8 tuần** theo quy trình Agile/Scrum, chia làm 4 Sprint phát triển kết hợp viết test song song.

| Giai đoạn | Thời gian | Thành phẩm chính bàn giao |
| :--- | :--- | :--- |
| **1. Phân tích yêu cầu** | Tuần 1 | Tài liệu đặc tả yêu cầu, danh sách User Stories cho 4 nhóm chức năng, đặc tả Use Case và bản vẽ khung giao diện (Wireframe). |
| **2. Thiết kế hệ thống** | Tuần 1–2 | Lược đồ cơ sở dữ liệu (ERD), sơ đồ luồng xử lý (Activity/Sequence Diagrams), tài liệu API trên Swagger và thiết kế giao diện UI chi tiết. |
| **3. Cài đặt phần mềm** | Tuần 2–7 | Mã nguồn ứng dụng Flutter và Backend FastAPI/PostgreSQL hoàn thiện dần qua 4 Sprint. |
| **4. Kiểm thử phần mềm & CI/CD** | Tuần 5–8 | Tài liệu Test Plan, bộ Unit test, Integration test cho API, Widget test, pipeline CI/CD chạy tự động và danh sách theo dõi lỗi (Bug Report). |
| **5. Triển khai & Nghiệm thu** | Tuần 7–8 | File cài đặt APK cho Android, hệ thống Backend chạy bằng Docker trên VPS có cấu hình HTTPS, tài liệu hướng dẫn sử dụng và video demo. |

### 4.1 Phân tích yêu cầu
- **Thời gian:** Tuần 1.
- **Nội dung thực hiện:**
  * Cả 4 thành viên cùng họp để chốt nghiệp vụ: thống nhất các thông tin cần có trên một hóa đơn, cách xử lý số tiền lẻ khi chia đều, luồng duyệt hóa đơn nhóm và cách hoạt động của thuật toán bù trừ nợ.
  * Viết tài liệu phân tích: Liệt kê các User Stories kèm tiêu chí nghiệm thu (Acceptance Criteria) cho từng module.
- **Thành phẩm:** Tài liệu Requirements, Use Case Specifications và Wireframe phác thảo các màn hình.

### 4.2 Thiết kế hệ thống
- **Thời gian:** Tuần 1 – 2.
- **Nội dung thực hiện:**
  * Thiết kế CSDL PostgreSQL: Vẽ sơ đồ ERD cho các bảng `users`, `groups`, `group_members`, `expenses`, `expense_items`, `item_allocations`, `settlements`.
  * Thiết kế REST API: Quy định cấu trúc JSON trả về, mã lỗi HTTP, cách phân trang và cơ chế gửi token JWT.
  * Thiết kế thuật toán rút gọn nợ (Debt Simplification Algorithm): Xây dựng công thức tính và tạo sẵn một số bộ dữ liệu nợ chéo mẫu để kiểm tra logic.
- **Thành phẩm:** Sơ đồ ERD, file đặc tả OpenAPI, sơ đồ Activity Diagrams và bản thiết kế UI trên Figma.

### 4.3 Cài đặt phần mềm
- **Thời gian:** Tuần 2 – 7 (Chia thành 4 Sprint):
  * **Sprint 0 (Tuần 2 – 3) - Dựng khung dự án & Quản lý Tài khoản (G1):** Khởi tạo project Flutter và FastAPI, viết file cấu hình Docker; làm xong chức năng Đăng ký, Đăng nhập JWT, Chế độ khách (Guest mode) và thêm/sửa/xóa hóa đơn thủ công cơ bản.
  * **Sprint 1 (Tuần 4) - Chi tiêu nhóm & Phân bổ thụ hưởng (G3):** Làm tính năng tạo nhóm, thêm thành viên, đưa hóa đơn vào nhóm, chia tiền từng món hàng cho nhiều người và luồng chủ hóa đơn bấm duyệt (Approval workflow).
  * **Sprint 2 (Tuần 5 – 6) - Quyết toán nợ & Tối ưu chuyển khoản (G4):** Viết code thuật toán rút gọn nợ trên Backend, làm màn hình hiển thị bảng công nợ, nút xác nhận thanh toán hai chiều và sinh mã VietQR.
  * **Sprint 3 (Tuần 7) - Quét OCR hóa đơn & Tìm kiếm (G2):** Tích hợp Google ML Kit vào app Flutter, viết hàm regex tách tên món và giá tiền từ chuỗi văn bản OCR, làm tính năng gợi ý danh mục và tìm kiếm lịch sử mua hàng.

### 4.4 Kiểm thử phần mềm & CI/CD
- **Thời gian:** Tuần 5 – 8 (Chạy song song với quá trình code ở các Sprint).
- **Nội dung thực hiện:**
  * **Thiết lập CI/CD (GitHub Actions):** Cấu hình workflow tự động chạy mỗi khi có người tạo Pull Request: kiểm tra cú pháp và chuẩn trình bày code (`flutter analyze`, `flake8`), sau đó chạy toàn bộ test suite.
  * **Unit Testing:** Tập trung viết test cho các hàm xử lý logic dễ sai sót nhất: hàm rút gọn nợ trong nhóm (test các trường hợp nợ vòng tròn, nợ chéo nhiều người), hàm regex tách dòng hàng từ text OCR, và hàm chia tiền lẻ.
  * **API & Integration Testing:** Dùng `pytest` và `httpx` để test liền mạch luồng gọi API trên Backend: từ lúc tạo hóa đơn $\rightarrow$ chia tiền vào nhóm $\rightarrow$ chủ hóa đơn duyệt $\rightarrow$ tính ra bảng nợ cuối cùng.
  * **UI & Widget Testing:** Viết test kiểm tra các form nhập liệu, màn hình chụp ảnh và danh sách hóa đơn trên Flutter.
- **Thành phẩm:** Tài liệu Test Plan, source code của các bài test, báo cáo độ phủ code (Coverage Report) và nhật ký sửa lỗi.

### 4.5 Triển khai & Bảo trì
- **Thời gian:** Tuần 7 – 8.
- **Nội dung thực hiện:**
  * Đưa backend lên VPS qua Docker Compose, cấu hình Nginx làm Reverse Proxy và cài chứng chỉ SSL miễn phí bằng Let's Encrypt.
  * Build ứng dụng ra file APK, cài lên điện thoại Android thật của các thành viên để chạy kiểm thử tổng thể (Smoke Test).
  * Viết hướng dẫn cài đặt, hướng dẫn sử dụng và quay video demo sản phẩm để chuẩn bị báo cáo.

---

# 5. **Kế hoạch nhân sự, SDLC & Chi phí** {#5-kế-hoạch-nhân-sự-sdlc--chi-phí}

### 5.1 Nguyên tắc phân công theo SDLC
Theo đúng yêu cầu của giảng viên hướng dẫn: **Không chia việc theo kiểu cắt ngang từng công đoạn (không để một người chỉ làm báo cáo, một người chỉ vẽ thiết kế hay một người chỉ ngồi code)**. Nhóm phân chia công việc theo **Module chức năng (Module Ownership)**:
- Mỗi thành viên đứng ra phụ trách chính (**Lead Owner**) một trong 4 nhóm chức năng của ứng dụng.
- Người phụ trách module nào sẽ **tự làm từ đầu đến cuối cả 5 bước trong quy trình SDLC** của module đó: từ phân tích yêu cầu, thiết kế DB/API/giao diện, code cả Backend lẫn Frontend, viết test cho đến viết phần báo cáo tương ứng.
- Ngoài module riêng, mỗi người sẽ nhận thêm một đầu việc chung (như dựng khung DB, dựng CI/CD, quản lý Jira) để hỗ trợ cả nhóm.

### 5.2 Ma trận trách nhiệm SDLC của từng thành viên

| Thành viên / MSSV | Phân tích yêu cầu (Requirements) | Thiết kế hệ thống (Design) | Lập trình (Implementation) | Kiểm thử (Testing) | Viết tài liệu (Documentation) |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Nguyễn Quốc Huy**<br>(24120063) | **Chính: Module 2**<br>(Hóa đơn & OCR) | Thiết kế bảng Hóa đơn, API OCR & Giao diện Flutter | Code API Hóa đơn & Màn hình chụp ảnh/nhập hóa đơn Flutter | Viết Unit test cho bộ tách chữ OCR & Widget test | Viết báo cáo phần Module 2 & Sơ đồ kiến trúc chung |
| **Nguyễn Phước Khang**<br>(24120189) | **Chính: Module 1**<br>(Xác thực & Tài khoản) | Thiết kế bảng Users, API Auth JWT & Luồng phân quyền | Code FastAPI phần Auth & Màn hình Đăng nhập/Hồ sơ Flutter | Viết API test cho luồng đăng nhập, hết hạn Token & Phân quyền | Viết báo cáo phần Module 1 & Phần bảo mật hệ thống |
| **Nguyễn Lê Minh Quân**<br>(24120219) | **Chính: Module 4**<br>(Quyết toán nợ & Tối ưu) | Thiết kế mô hình Đồ thị nợ, API Settlement & Màn hình VietQR | Code thuật toán rút gọn nợ trên FastAPI & Màn hình Quyết toán | Viết Test cases cho các ca nợ chéo, cấu hình CI/CD tự động | Viết báo cáo phần Module 4 & Kế hoạch kiểm thử CI/CD |
| **Võ Đình Trường**<br>(24120234) | **Chính: Module 3**<br>(Chi tiêu nhóm & Phân bổ) | Thiết kế bảng Groups/Allocations & Luồng duyệt hóa đơn | Code API Nhóm/Chia tiền & Màn hình Duyệt chi tiêu trên Flutter | Viết Test cases chia tiền lẻ & Luồng nhiều người cùng xác nhận | Viết báo cáo phần Module 3 & Theo dõi tiến độ trên Jira/Git |

### 5.3 Phân công chi tiết theo Module chức năng

```mermaid
classDiagram
    class Module1_Auth {
        +Nguyễn Phước Khang (Chủ trì)
        +Đăng ký, Đăng nhập JWT, Đổi mật khẩu
        +Hồ sơ cá nhân & Thông tin ngân hàng
        +Chế độ khách (Guest Mode)
    }
    class Module2_Expense {
        +Nguyễn Quốc Huy (Chủ trì)
        +Quản lý hóa đơn thủ công
        +Google ML Kit OCR On-device
        +Bóc tách dòng hàng & Tra cứu thông minh
    }
    class Module3_Group {
        +Võ Đình Trường (Chủ trì)
        +Quản lý nhóm chi tiêu
        +Phân chia từng món cho nhiều người
        +Quy trình phê duyệt thụ hưởng
    }
    class Module4_Settlement {
        +Nguyễn Lê Minh Quân (Chủ trì)
        +Bảng cân đối công nợ
        +Thuật toán tối ưu hóa chuyển tiền
        +Đối chiếu thanh toán & Mã VietQR
    }
    Module1_Auth <|-- Module2_Expense : Phục vụ
    Module2_Expense <|-- Module3_Group : Chia sẻ
    Module3_Group <|-- Module4_Settlement : Quyết toán
```

- **Module 1: Quản lý Xác thực & Tài khoản (Phụ trách: Nguyễn Phước Khang)**
  * *Công việc cụ thể:* Viết User stories phần tài khoản; thiết kế bảng dữ liệu người dùng; code API xác thực bên FastAPI (mã hóa mật khẩu bằng bcrypt, cấp và kiểm tra JWT) cùng các màn hình đăng nhập, hồ sơ trên Flutter; viết unit test cho luồng đăng nhập; viết tài liệu kỹ thuật cho Module 1.
- **Module 2: Hóa đơn, OCR & Tra cứu thông minh (Phụ trách: Nguyễn Quốc Huy)**
  * *Công việc cụ thể:* Viết đặc tả yêu cầu cho phần hóa đơn và quét ảnh; thiết kế hai bảng `expenses` và `expense_items`; tích hợp thư viện ML Kit vào Flutter, viết hàm regex tách tên món hàng/giá tiền và API lưu hóa đơn; chuẩn bị tập ảnh chụp hóa đơn thực tế để test độ chính xác của OCR; viết tài liệu cho Module 2.
- **Module 3: Chi tiêu nhóm & Phân bổ thụ hưởng (Phụ trách: Võ Đình Trường)**
  * *Công việc cụ thể:* Xác định luồng chia tiền nhóm; thiết kế bảng trung gian `item_allocations`; code API quản lý nhóm, chia sẻ hóa đơn và làm giao diện tích chọn món, duyệt hóa đơn trên Flutter; viết kịch bản test luồng duyệt; quản lý bảng phân việc của nhóm trên Jira.
- **Module 4: Quyết toán nợ & Tối ưu chuyển khoản (Phụ trách: Nguyễn Lê Minh Quân)**
  * *Công việc cụ thể:* Tìm hiểu và cài đặt thuật toán rút gọn đồ thị nợ; thiết kế bảng `settlements` và các API thanh toán; code logic bù trừ công nợ trên FastAPI, làm màn hình xem bảng nợ và hiển thị mã VietQR trên Flutter; viết bộ unit test kiểm tra các trường hợp nợ vòng, nợ chéo phức tạp; thiết lập pipeline CI/CD bằng GitHub Actions cho cả nhóm.

### 5.4 Kế hoạch chi phí phát triển và vận hành

#### Bảng chi phí trong giai đoạn làm đồ án (8 tuần)
Nhóm ưu tiên dùng các công cụ và thư viện mã nguồn mở miễn phí, chỉ tốn chi phí thuê máy chủ VPS để chạy thử nghiệm và phục vụ buổi demo.

| Khoản mục chi phí | Chi tiết thực hiện | Chi phí dự kiến (VND) |
| :--- | :--- | :--- |
| **Nhân công dự án** | 4 sinh viên tự thực hiện, trung bình 12–15 giờ/người/tuần trong 8 tuần (không tính chi phí thuê ngoài) | 0 |
| **Máy chủ thử nghiệm (Cloud VPS)** | Thuê 01 Cloud VPS cấu hình 2 vCPU, 2GB RAM để chạy Backend và PostgreSQL (300.000 VND/tháng × 2 tháng) | 600.000 |
| **Công cụ phát triển & Thư viện** | Flutter SDK, FastAPI, PostgreSQL, Docker, Git/GitHub Actions, Google ML Kit (bản chạy trên thiết bị miễn phí) | 0 |
| **Tổng chi phí phát triển dự án** | | **600.000 VND** |

#### Dự toán chi phí vận hành thực tế năm đầu (Giả định quy mô ~1.000 người dùng thường xuyên)

| Hạng mục chi phí | Chi tiết và căn cứ tính toán | Dự toán năm đầu (VND) |
| :--- | :--- | :--- |
| **Máy chủ Production chính** | Cloud VPS 4 vCPU, 4GB RAM, 80GB SSD (780.000 VND/tháng) | 9.360.000 |
| **Máy chủ Staging / Test** | Cloud VPS cấu hình nhỏ để chạy thử tính năng trước khi cập nhật (220.000 VND/tháng) | 2.640.000 |
| **Lưu trữ CSDL & Sao lưu định kỳ** | Chi phí dịch vụ tự động backup database hàng ngày lên cloud | 2.160.000 |
| **Dịch vụ gửi Email xác thực** | Gửi email đặt lại mật khẩu (dùng gói miễn phí của Resend/SendGrid, dự trù kinh phí nếu vượt hạn mức) | 300.000 |
| **Tên miền & Chứng chỉ SSL** | Mua 01 tên miền `.com` hoặc `.vn` theo năm, dùng SSL miễn phí từ Let's Encrypt | 300.000 |
| **Giám sát hệ thống & Log lỗi** | Theo dõi trạng thái server và ghi nhận lỗi ứng dụng (gói cơ bản của Sentry / Uptime monitoring) | 720.000 |
| **Chi phí dự phòng (12%)** | Dự trù khi cần nâng cấp băng thông hoặc dung lượng ổ cứng đột xuất | 1.857.600 |
| **Tổng chi phí vận hành năm đầu** | | **17.337.600 VND** |

---

# 6. **Quản trị dự án & Cam kết minh bạch AI** {#6-quản-trị-dự-án--cam-kết-minh-bạch-ai}

### 6.1 Quản trị công việc (Trello / Jira)
- Các yêu cầu trong 4 nhóm chức năng được chia nhỏ thành các User Story, Task và Subtask trên bảng **Jira / Trello** của nhóm.
- Mỗi task đều gắn tên người làm, hạn chót (Deadline) và cập nhật trạng thái rõ ràng (`To Do` $\rightarrow$ `In Progress` $\rightarrow$ `In Review` $\rightarrow$ `Done`).
- Nhóm họp cố định mỗi tuần một lần để xem lại tiến độ, gỡ vướng mắc kỹ thuật và điều chỉnh công việc cho tuần tiếp theo.

### 6.2 Quản lý mã nguồn & Báo cáo qua Git
- **Lưu trữ code và tài liệu Markdown:** Toàn bộ source code cũng như các file báo cáo của môn học (Template 0, 1, 2, 3 viết dưới dạng `.md`) đều được đưa lên kho lưu trữ Git để theo dõi lịch sử chỉnh sửa.
- **Quy tắc viết Git Commit:** Mỗi thành viên dùng đúng tài khoản Git cá nhân đã đăng ký với giảng viên (MSSV - Git Username). Nhóm thống nhất **không gom code để commit một lần vào cuối kỳ**, mà chia nhỏ commit theo từng đầu việc hoàn thành với cú pháp Conventional Commits:
  * `feat: <nội dung>` (Thêm tính năng mới)
  * `fix: <nội dung>` (Sửa lỗi)
  * `docs: <nội dung>` (Cập nhật tài liệu Markdown)
  * `test: <nội dung>` (Viết thêm hoặc sửa test case)
  * `refactor: <nội dung>` (Chỉnh sửa, dọn dẹp lại cấu trúc code)
- **Quy trình chia nhánh (Git Branching):** Mỗi tính năng được làm trên một nhánh riêng đặt tên theo mẫu `<username>/<tên-chức-năng>`. Muốn gộp code vào nhánh `main` bắt buộc phải tạo Pull Request, chạy qua hết các bài test tự động trên CI/CD và có ít nhất một thành viên khác trong nhóm đọc duyệt (Peer Review).

### 6.3 Cam kết minh bạch khi sử dụng AI
- **Ghi chép nhật ký sử dụng:** Khi dùng các công cụ AI (như Antigravity, ChatGPT, GitHub Copilot) để hỗ trợ trong quá trình làm đồ án, các thành viên sẽ ghi lại vào file `docs/ai_logs/AI_Usage_Log.md`, nêu rõ đã dùng AI vào việc gì (ví dụ: hỏi cú pháp Flutter, gợi ý biểu thức regex, tạo dữ liệu mẫu để test).
- **Tự kiểm tra và chịu trách nhiệm:** Nhóm không sao chép nguyên văn kết quả từ AI một cách máy móc. Mọi đoạn code hay nội dung tham khảo từ AI đều phải được người phụ trách tự đọc hiểu, chạy thử, viết test kiểm tra lại và chịu trách nhiệm hoàn toàn nếu xảy ra lỗi.

---

# 7. **Phiếu rà soát và đóng góp cá nhân - Nguyễn Lê Minh Quân** {#7-phiếu-rà-soát-và-đóng-góp-cá-nhân---nguyễn-lê-minh-quân}

**Họ và tên:** Nguyễn Lê Minh Quân  
**MSSV:** 24120219  
**Góc nhìn chuyên môn phụ trách rà soát:** Tính khả thi về mặt kỹ thuật, Kế hoạch chia Sprint, Chiến lược viết test tự động và thiết lập CI/CD.

## 7.1 Ý kiến rà soát về Bài toán & Phạm vi
- **Nhận xét:** Bản nháp ban đầu của nhóm liệt kê tới 20 user stories nhỏ lẻ nên nhìn khá dàn trải. Trong khi đó, yêu cầu của giảng viên là dự án chỉ nên gom lại dưới 5 nhóm chức năng nhưng phải có độ khó nhất định.
- **Đề xuất điều chỉnh:** Mình đã đề xuất với nhóm gom và sắp xếp lại toàn bộ tính năng thành **4 nhóm chức năng chính**:
  1. *Authentication & User Profile*
  2. *Expense Management & On-device OCR*
  3. *Group Expenses & Item Allocation*
  4. *Debt Settlement & Optimization Engine*
- **Tác dụng:** Giúp phạm vi đồ án gọn và rõ ràng hơn, cắt bỏ được những tính năng phụ không cần thiết (như chat trong app hay tích hợp cổng thanh toán thật) để cả nhóm tập trung làm kịp trong 8 tuần.
- **Trạng thái:** Cả nhóm đã đồng ý và cập nhật vào báo cáo.

## 7.2 Ý kiến rà soát về Giải pháp kỹ thuật & Khả năng kiểm thử
- **Nhận xét:** Hai phần khó nhất của app là đọc hóa đơn bằng OCR và thuật toán rút gọn nợ cần phải có tiêu chí đánh giá đúng/sai rõ ràng để viết test tự động, tránh tình trạng chỉ làm giao diện chạy demo đơn giản mà phần tính toán bên dưới bị hổng.
- **Đề xuất điều chỉnh:**
  * Đối với **Module 4 (Quyết toán nợ - phần mình phụ trách)**: Mình sẽ chuẩn bị sẵn bộ test cho các trường hợp dễ lỗi (Edge cases) như: nợ vòng tròn ($A \rightarrow B \rightarrow C \rightarrow A$), nợ chéo giữa nhiều người trong nhóm, và trường hợp chia hóa đơn ra số tiền lẻ bị lệch 1–2 đồng khi làm tròn. Phần thuật toán này sẽ được viết Unit test kiểm tra kỹ trước khi gắn vào API.
  * Đối với **Module 2 (OCR)**: Đề xuất bạn Huy gom một bộ ảnh chụp hóa đơn thật với nhiều kiểu in và độ sáng khác nhau để làm dữ liệu chuẩn, dùng để đo xem hàm regex tách đúng được bao nhiêu phần trăm.
- **Trạng thái:** Cả nhóm đã thống nhất.

## 7.3 Ý kiến rà soát về Kế hoạch Sprint & Đường ống CI/CD
- **Nhận xét:** Nếu đợi code xong hết vào tuần 7–8 mới bắt đầu ngồi test thủ công thì lúc phát hiện ra lỗi sẽ không kịp thời gian sửa.
- **Đề xuất điều chỉnh:**
  * Bắt đầu viết và chạy test chuyên sâu ngay từ Tuần 5 (song song với Sprint 2).
  * Dựng luôn luồng **CI/CD trên GitHub Actions** ngay từ Sprint 0 để tự động chạy các bước: kiểm tra lỗi cú pháp (Linter) $\rightarrow$ kiểm tra định dạng code $\rightarrow$ chạy Unit test $\rightarrow$ chạy Integration test mỗi khi có thành viên mở Pull Request.
  * Đặt quy tắc gộp code (Quality Gate): Pull Request nào làm gãy test hoặc chưa qua được bước kiểm tra tự động thì chưa được gộp vào nhánh `main`.
- **Trạng thái:** Cả nhóm đã thống nhất.

## 7.4 Ý kiến rà soát về Phân công nhân sự theo quy định SDLC
- **Nhận xét:** Cách ghi phân công lúc đầu của nhóm hơi thiên về chia theo mảng (người chuyên làm giao diện Flutter, người chuyên làm Backend), dễ bị hiểu nhầm là chia việc theo công đoạn và trái với quy định của môn học.
- **Đề xuất điều chỉnh:**
  * Sửa lại cách phân công theo đúng mô hình **Phụ trách trọn gói từng Module chức năng**. Cá nhân mình (Nguyễn Lê Minh Quân) nhận làm trọn vẹn cả 5 bước trong quy trình SDLC cho **Module 4 (Quyết toán nợ & Tối ưu chuyển khoản)**: từ viết User stories $\rightarrow$ thiết kế bảng DB và API $\rightarrow$ code thuật toán trên FastAPI và làm màn hình trên Flutter $\rightarrow$ viết Unit/Integration test $\rightarrow$ viết báo cáo cho module này.
  * Ba bạn còn lại trong nhóm cũng phụ trách xuyên suốt cả 5 bước SDLC cho module của mình.
- **Trạng thái:** Cả nhóm đã thống nhất.

## 7.5 Tổng kết đóng góp cá nhân của Nguyễn Lê Minh Quân
- **Các phần việc mình đã trực tiếp thực hiện trong bản báo cáo này:**
  * Gom nhóm và viết lại mô tả cho 4 nhóm chức năng chính theo đúng yêu cầu giới hạn phạm vi của môn học.
  * Lập bảng ma trận phân công trách nhiệm SDLC cho 4 thành viên để đảm bảo ai cũng tham gia đủ các bước làm phần mềm.
  * Thiết kế luồng xử lý cho Module 4 (cách hoạt động của thuật toán rút gọn nợ và cách tạo mã VietQR).
  * Lên kế hoạch kiểm thử tự động, định nghĩa điều kiện duyệt Pull Request và thiết kế luồng chạy CI/CD trên GitHub Actions.
- **Ngày rà soát hoàn tất:** 29/10/2026.