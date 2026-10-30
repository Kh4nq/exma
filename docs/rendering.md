# Render Markdown thành PDF cho toàn repo

## Nguyên tắc sử dụng lâu dài

Bộ render phục vụ mọi tài liệu trong repo, bao gồm template 0, 1, 2, 3 và các template tương lai có cấu trúc hoàn toàn khác. **Không cố định tên mục, số mục, thứ tự chương hoặc nội dung theo template 0.** Chỉ dùng chung cách trình bày. Không lấy nội dung, tên nhóm hoặc thành viên của tài liệu tham khảo để điền vào báo cáo của nhóm.

Mẫu tham khảo có bìa xanh, Times New Roman, tiêu đề xanh, bảng có hàng đầu xanh và header/footer. Bộ theme mô phỏng phong cách này; không cam kết giống từng pixel hoặc giữ cùng số trang khi nội dung thay đổi. Mẫu gốc dùng Letter; có thể đổi sang A4 trong cấu hình.

## Cài một lần cho mỗi máy clone repo

Cần Python 3.10+ và kết nối mạng lúc cài. Chạy tại thư mục gốc:

```powershell
powershell -ExecutionPolicy Bypass -File tools/docs/setup.ps1
```

Thư viện và Chromium được cài riêng trong `.venv-docs/` và `.cache/docs-browser/`; không cần cài Pandoc riêng. Các thư mục này không đưa lên Git. Máy khác clone repo chỉ cần chạy lại lệnh cài. Nếu đã tạo venv bằng uv, có thể dùng `uv pip install --python .venv-docs/Scripts/python.exe -r tools/docs/requirements.txt` thay cho pip.

## Render hằng ngày

```powershell
# Một file ở bất kỳ vị trí nào trong repo
.\render-docs.ps1 docs/reports/template0/draft/NguyenLeMinhQuan_report.md --title "Project Proposal"

# Ví dụ có cấu trúc khác Project Proposal
.\render-docs.ps1 tools/docs/examples/requirements.md

# Tất cả file Markdown bên dưới một thư mục, giữ cây thư mục trong kết quả
.\render-docs.ps1 --all docs/reports

# Bảng nhiều cột: dùng giấy ngang; tài liệu ngắn: bỏ bìa và mục lục
.\render-docs.ps1 path/to/ai-report.md --landscape --title "Báo cáo sử dụng AI"
.\render-docs.ps1 path/to/note.md --no-cover --no-toc
```

PDF nằm trong `build/docs/`, không ghi đè Markdown. Render một file giữ đường dẫn tính từ gốc repo; `--all` giữ đường dẫn tính từ thư mục đã chọn. Dùng `--output-dir path/to/output` để đổi nơi lưu. Khi chạy từ ngoài repo, dùng đường dẫn đầy đủ tới `render-docs.ps1` và file đầu vào.

Chạy Python trực tiếp cũng được:

```powershell
.venv-docs/Scripts/python.exe tools/docs/render.py --help
```

Linux/macOS: tạo venv bằng `python3 -m venv .venv-docs`, cài requirements bằng `.venv-docs/bin/python -m pip install -r tools/docs/requirements.txt`, đặt `PLAYWRIGHT_BROWSERS_PATH` thành đường dẫn tuyệt đối `<repo>/.cache/docs-browser` rồi chạy `.venv-docs/bin/python -m playwright install --with-deps chromium`. Dùng `.venv-docs/bin/python tools/docs/render.py ...` để render.

## Cấu hình chung và riêng

- `tools/docs/style.yaml`: tên nhóm, môn học, trường, khổ giấy, bật/tắt bìa, mục lục, ngắt trang trước mục cấp 1.
- `tools/docs/theme.css`: font, màu sắc, khoảng cách, tiêu đề, bảng, khối code, hình và trang bìa.
- `--config path/to/style.yaml`: dùng một file cấu hình chung khác; không cần sửa renderer.

Mỗi file có thể có YAML đầu file. Không bắt buộc sửa các file Markdown cũ. Không có `title` thì dùng tên file, hoặc truyền `--title`.

```yaml
---
title: Software Requirements Specification
render:
  paper: A4
  landscape: false
  cover: true
  toc: true
  toc-depth: 3
  section-page-breaks: true
---
```

Các trường văn bản `project`, `cover-project`, `course`, `department`, `faculty`, `institution` cũng có thể đặt riêng trong YAML. Thứ tự ưu tiên: cấu hình chung → YAML của tài liệu → cờ dòng lệnh. Có thể đặt `logo` trong file cấu hình chung, là đường dẫn ảnh tính từ file cấu hình; mặc định không chèn logo vì chưa có asset chính thức của nhóm.

## Quy ước nội dung

- Dùng `#` đến `######` cho tiêu đề. Mục lục lấy từ tiêu đề thật, tự xác định số trang và có liên kết bấm được. Nội dung bắt đầu từ trang 1 sau bìa/mục lục. Không cần cùng số cấp hay cùng tên mục giữa các tài liệu.
- Renderer giữ nguyên cách đánh số do tác giả viết, không tự thêm số. Một số mục cấp 1 có sẵn số sẽ được trình bày với số lớn màu xanh.
- Hỗ trợ Markdown của Pandoc: bảng pipe/simple/multiline, thuộc tính ID, danh sách, code block, hình, liên kết, chú thích và công thức MathML. Bảng HTML dùng được cho ô gộp.
- Đường dẫn hình tính từ file Markdown. Ảnh bị thiếu làm render báo lỗi; bổ sung đúng asset trước khi xuất. Hình hoặc code không được tự biến thành nội dung khác.
- Không tự xóa mục lục viết tay. Nếu file đã có mục lục, bỏ phần đó trong nội dung hoặc dùng `--no-toc` để tránh hai mục lục. Số trang viết tay trong Markdown không tự cập nhật.
- Bảng dài được phép qua nhiều trang và lặp hàng tiêu đề. Bảng rất rộng nên chọn `landscape: true`; vẫn cần xem PDF nếu một ô chứa quá nhiều nội dung.
- Có thể dùng fenced div `::: {.page-break}` để ngắt trang, `::: {.keep-together}` cho khối ngắn cần giữ cùng trang, `::: {.small}` cho chữ nhỏ. Kết thúc khối bằng `:::`.
- Mermaid/PlantUML chưa được chuyển thành hình tự động; xuất SVG/PNG rồi nhúng bằng cú pháp hình Markdown. Các link file `.md` vẫn giữ nguyên đích, không tự chuyển thành PDF.
- Times New Roman được dùng nếu có trên máy; fallback là Liberation Serif/serif. Muốn kết quả đồng nhất giữa các hệ điều hành, cần cùng bộ font được cấp phép hoặc đổi theme sang một font chung.

## Kiểm tra và xử lý lỗi

Renderer trả exit code khác 0 khi có lỗi. Render hàng loạt tiếp tục với các file còn lại và báo rõ file thất bại. PDF cũ chỉ được thay khi file mới đã tạo thành công. Bộ render không chạy lệnh shell hay JavaScript lấy từ Markdown.

```powershell
.venv-docs/Scripts/python.exe -m unittest discover -s tools/docs/tests -v
```

Sau khi đổi CSS, xem lại PDF ví dụ và ít nhất một tài liệu có bảng dài. Kiểm tra tiếng Việt, bảng qua trang, hình, header/footer và mục lục. Việc viết đúng nội dung/yêu cầu của giáo viên vẫn thuộc về tài liệu Markdown.

Tài liệu kỹ thuật: [Pandoc Markdown](https://pandoc.org/MANUAL.html), [Playwright PDF](https://playwright.dev/docs/api/class-page#page-pdf).
