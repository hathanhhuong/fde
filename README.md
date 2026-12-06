# FDE — Học Forward Deployed Engineer

Repo học tập: tài liệu khóa học, code thử nghiệm, và sản phẩm làm ra trong quá trình học
(AI Fluency for Builders, Claude Platform & Model Foundations, API Catalog).

## Cấu trúc

| Folder | Chứa gì |
|---|---|
| `docs/` | Ghi chú của mình, viết bằng Markdown |
| `reference/` | Tài liệu gốc của khóa học (PDF, docx, pptx) |
| `experiments/` | Code thử nhanh, được phép lộn xộn |
| `projects/` | Sản phẩm đã chạy được, mỗi cái có README riêng |
| `scripts/` | Tiện ích dùng lại ở nhiều nơi |

Mỗi folder có README riêng nói rõ quy ước đặt tên bên trong.

## Chuẩn bị môi trường

```bash
cp .env.example .env     # rồi mở .env điền ANTHROPIC_API_KEY
```

`.env` đã được `.gitignore` loại trừ nên không bị đẩy lên GitHub.

## Lưu công việc lên GitHub

```bash
git add .
git commit -m "Mô tả ngắn việc vừa làm"
git push
```

Xem đang thay đổi gì: `git status`. Xem lịch sử: `git log --oneline`.

## Quy ước đặt tên file

Tên file và folder: **chữ thường, không dấu, nối bằng dấu gạch ngang**, không khoảng trắng.

```
tot:   04-chon-mo-hinh-va-effort.pdf
tranh: 4 - Chọn mô hình và effort trong Claude.pdf
```

Lý do: khoảng trắng phải bọc dấu ngoặc kép mỗi lần gõ lệnh, còn chữ có dấu thì một số
công cụ và máy khác hiển thị sai hoặc không mở được. Số thứ tự `01-`, `02-` ở đầu để
file tự sắp đúng thứ tự bài học.

Riêng `README.md` viết hoa theo thông lệ chung — GitHub nhận ra tên này và hiển thị
nội dung nó ngay trên trang folder.

## Nguyên tắc

- Không commit khóa API. Secret để trong `.env`.
- Ghi chú viết Markdown, không viết Word — để git so sánh được từng dòng.
- Tài liệu binary trong `reference/` chỉ để tra cứu, hạn chế sửa đi sửa lại.
