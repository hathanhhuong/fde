# 01 — Claude Platform 101

Thực hành gọi Claude CLI ở chế độ không tương tác (`-p`), chọn model và đặt system prompt.

Tài liệu bài: [../../reference/03-claude-platform-foundations.docx](../../reference/03-claude-platform-foundations.docx)
Giải thích từng flag: [../../docs/claude-cli-cheatsheet.md](../../docs/claude-cli-cheatsheet.md)
Mổ xẻ prompt: [../../docs/prompt-tong-hop.md](../../docs/prompt-tong-hop.md)

## Bài 1 — Đóng vai help desk

```powershell
claude -p "Tôi không đăng nhập được dù đã đổi mật khẩu hôm qua." --model haiku --system-prompt "Bạn là nhân viên help desk của công ty ABC. Xưng 'em', gọi khách là 'anh/chị'. Trả lời đúng 3 bước đánh số. Câu cuối luôn là: 'Anh/chị cần em hỗ trợ thêm gì không ạ?'" --disallowedTools "*"
```

Điều cần quan sát: chạy hai lần sẽ ra hai câu trả lời **khác nhau** về từ ngữ, nhưng vẫn giữ đúng 3 bước và đúng câu kết. System prompt ràng buộc được cấu trúc, không ràng buộc được từng chữ.

## Bài 2 — Review code qua pipe

File [add.js](add.js) chứa một lỗi cố ý: tên hàm là `add` nhưng thân hàm làm phép trừ.

```powershell
Get-Content add.js | claude -p "Review this code:" --model sonnet --system-prompt "You are a terse senior code reviewer. Give feedback in one paragraph." --disallowedTools "*"
```

Điều cần quan sát: Sonnet có phát hiện ra `a - b` không khớp với tên hàm `add` không.

## Điều rút ra

- `-p` biến Claude thành một lệnh dùng được trong script, không phải chỉ là chỗ chat.
- `--disallowedTools "*"` giữ kết quả gọn và lặp lại được, vì Claude không đi đọc file hay chạy lệnh ngoài yêu cầu.
- Chọn model theo loại việc: Haiku cho việc theo khuôn, Sonnet khi cần suy luận.
- PowerShell ghi file rỗng mà không báo lỗi. Luôn kiểm tra lại bằng `(Get-Item <file>).Length`.
