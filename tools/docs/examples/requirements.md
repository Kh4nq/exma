---
title: Minh họa tài liệu yêu cầu
render:
  paper: A4
  toc-depth: 3
---

# 1 Phạm vi và thuật ngữ

Đây là **nội dung minh họa bộ render**, không phải yêu cầu nghiệp vụ đã chốt của ExMa.
File này dùng bố cục độc lập với Project Proposal và các template của môn học.

## Định nghĩa

Một tài liệu có thể chứa danh sách, bảng, hình, trích dẫn, mã nguồn và chú thích[^note].

- Yêu cầu thứ nhất.
- Yêu cầu thứ hai với chữ *nghiêng* và **đậm**.

> Style được dùng chung; tên mục và thứ tự nội dung do người viết quyết định.

[^note]: Chú thích cũng phải đọc được khi xuất sang PDF.

# 2 Các yêu cầu {#requirements}

| Mã | Nội dung | Tiêu chí kiểm tra |
| :--- | :--- | :--- |
| DEMO-01 | Hiển thị đúng tiếng Việt: Nguyễn, Trường, Quân, Phước. | Không mất dấu. |
| DEMO-02 | Một đoạn nội dung đủ dài để kiểm tra cách xuống dòng bên trong bảng có nhiều cột và nhiều từ. | Bảng nằm trong lề trang. |

## Ví dụ mã

```python
def greeting(name):
    return f"Xin chào, {name}!"
```

## Ví dụ công thức

$$ S = \sum_{i=1}^{n} x_i $$

# 3 Hình và liên kết

![Hình minh họa tương đối với file Markdown](flow.svg)

Quay lại [các yêu cầu](#requirements). Tham khảo [hướng dẫn Markdown của Pandoc](https://pandoc.org/MANUAL.html).
