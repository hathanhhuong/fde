# Claude CLI — các lệnh đã chạy và ý nghĩa từng phần

Ghi lại từ buổi thực hành bài *Claude Platform & Model Foundations*, chạy trên PowerShell 5.1 (Windows).

Tài liệu bài: [../reference/03-claude-platform-foundations.docx](../reference/03-claude-platform-foundations.docx)
Chỗ thực hành: [../experiments/01-claude-platform-101/](../experiments/01-claude-platform-101/)

---

## Chế độ `-p`: gọi Claude một lần rồi thoát

Bình thường gõ `claude` là mở phiên hội thoại. Thêm `-p` thì Claude trả lời **một lần** rồi thoát — dùng được trong script, trong pipe, trong file `.ps1`.

```powershell
claude -p "Tôi không đăng nhập được dù đã đổi mật khẩu hôm qua." --model haiku --system-prompt "Bạn là nhân viên help desk của công ty ABC. Xưng 'em', gọi khách là 'anh/chị'. Trả lời đúng 3 bước đánh số." --disallowedTools "*"
```

Tách ra từng phần:

| Phần | Làm gì |
|---|---|
| `-p "..."` | Câu hỏi của người dùng. Có `-p` nên trả lời xong là thoát, không vào phiên chat |
| `--model haiku` | Chọn model. Haiku nhanh và rẻ — đủ cho việc trả lời theo khuôn mẫu |
| `--system-prompt "..."` | Đặt vai và luật cho Claude. Đây là chỗ quyết định giọng điệu, định dạng, giới hạn |
| `--disallowedTools "*"` | Chặn **mọi** tool. Claude chỉ được viết chữ, không đọc file, không chạy lệnh, không tìm web |

### Vì sao phải chặn tool

Không chặn thì Claude có thể đi đọc file trong thư mục hoặc chạy lệnh để "giúp" bạn — trong khi bài tập chỉ cần nó trả lời như một nhân viên help desk. Chặn tool làm kết quả **gọn và lặp lại được**, đúng ý đồ của bài: đang kiểm tra khả năng ngôn ngữ của model, không phải khả năng dùng công cụ.

`--tools ""` cũng có tác dụng tương tự. Dùng `--disallowedTools "*"` thì rõ nghĩa hơn khi đọc lại.

---

## Đưa nội dung file vào Claude qua pipe

```powershell
Get-Content add.js | claude -p "Review this code:" --model sonnet --system-prompt "You are a terse senior code reviewer. Give feedback in one paragraph." --disallowedTools "*"
```

`Get-Content add.js` đọc file ra, dấu `|` đẩy nội dung đó vào Claude làm đầu vào. Câu sau `-p` là *chỉ thị*, nội dung file là *dữ liệu*.

Ở đây dùng `--model sonnet` chứ không phải haiku: đọc code và nhận xét cần suy luận nhiều hơn là trả lời theo khuôn.

---

## Tạo file nhiều dòng trong PowerShell — chỗ dễ sai nhất

Cách **đúng** trên PowerShell 5.1:

```powershell
@'
function add(a, b) {
  return a - b;
}
'@ | Set-Content add.js -Encoding utf8
```

Ba điều bắt buộc:

1. **`@'` và `'@`, dùng dấu nháy đơn.** Nháy đơn nghĩa là "lấy nguyên văn": `$`, backtick, dấu nháy bên trong đều giữ như đã gõ. Nếu dùng `@"` (nháy kép) thì PowerShell sẽ diễn giải `$biến` và backtick — code JavaScript hay bị hỏng vì thế.
2. **`'@` phải nằm ở đầu dòng, cột 0, không thụt lề.** Thụt vào một khoảng trắng là lỗi cú pháp.
3. **`-Encoding utf8`.** `Set-Content` mặc định ghi theo bảng mã ANSI của hệ thống, nên chữ có dấu sẽ thành ký tự lạ khi công cụ khác đọc file.

Lệnh tôi đã chạy trong buổi này bị ra **file rỗng 0 byte** vì thiếu mấy điều trên — mà PowerShell không báo lỗi gì, nên rất dễ tưởng là xong rồi.

Kiểm tra lại sau khi ghi, đừng tin ngay:

```powershell
Get-Content add.js          # xem nội dung
(Get-Item add.js).Length    # xem số byte, 0 là file rỗng
```

---

## Cạm bẫy PowerShell 5.1

Máy này là **Windows PowerShell 5.1**, không phải PowerShell 7. Những cú pháp sau **không chạy**:

```powershell
# SAI trên 5.1
lenh-a && lenh-b                  # && là lỗi cú pháp
$x = $a ? "co" : "khong"          # không có toán tử ba ngôi
$ten = $user?.Name                # không có ?.

# ĐÚNG
lenh-a; if ($?) { lenh-b }
if ($a) { $x = "co" } else { $x = "khong" }
if ($null -ne $user) { $ten = $user.Name }
```

In chữ có dấu ra console mà thấy ký tự lạ thì thêm dòng này đầu script:

```powershell
[Console]::OutputEncoding = [Text.Encoding]::UTF8
```

### Chạy file `.ps1`

Máy này chưa cho phép chạy script (`ExecutionPolicy` ở `CurrentUser` và `LocalMachine` đều chưa đặt, tức mặc định `Restricted`). Mở PowerShell chạy một lần:

```powershell
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
```

`RemoteSigned` = script tự viết thì chạy, script tải từ internet phải có chữ ký.

---

## Chọn model cho việc gì

Rút ra từ bài học, đối chiếu với các lệnh ở trên:

| Model | Dùng khi | Ví dụ trong buổi này |
|---|---|---|
| Haiku | Việc theo khuôn mẫu, cần nhanh, khối lượng lớn | Trả lời help desk theo 3 bước định sẵn |
| Sonnet | Cần suy luận vừa phải, cân bằng chất lượng và tốc độ | Review đoạn code |
| Opus | Đầu vào mơ hồ, phán đoán tinh tế, sản phẩm quan trọng | Chưa dùng trong buổi này |

---

## Mẫu để copy lần sau

```powershell
# Hỏi một câu, đóng vai, chặn tool
claude -p "<câu hỏi>" --model haiku --system-prompt "<vai và luật>" --disallowedTools "*"

# Đưa nội dung file vào cho Claude xử lý
Get-Content <file> | claude -p "<chỉ thị>" --model sonnet --disallowedTools "*"

# Tạo file nhiều dòng
@'
<nội dung>
'@ | Set-Content <file> -Encoding utf8
```
