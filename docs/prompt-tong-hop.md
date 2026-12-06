# Prompt — tổng hợp để học

Gom lại các prompt đã thực sự dùng trong buổi thực hành, mổ xẻ từng thành phần, và nối
với khung lý thuyết của bài *Claude Platform & Model Foundations*.

Tài liệu bài: [../reference/03-claude-platform-foundations.docx](../reference/03-claude-platform-foundations.docx)
Cú pháp lệnh và flag: [claude-cli-cheatsheet.md](claude-cli-cheatsheet.md)
Chỗ chạy thử: [../experiments/01-claude-platform-101/](../experiments/01-claude-platform-101/)

---

## 1. Prompt không phải bước đầu tiên

Điều quan trọng nhất của bài học: **chất lượng phiên làm việc được quyết định phần lớn
trước khi bạn gõ chữ đầu tiên của prompt.** Bốn lựa chọn đứng trước mọi prompt:

| Thứ tự | Quyết định | Câu hỏi |
|---|---|---|
| 1 | Entry point | Làm ở đâu — Chat, Project, Artifact hay Research? |
| 2 | Capability layer | Bật gì — Skills, Code Execution, Memory? |
| 3 | Model | Haiku, Sonnet hay Opus? |
| 4 | Context management | Giữ phiên mạch lạc thế nào khi dài ra? |

Prompt viết hay mà chọn sai 4 cái này thì vẫn phải nạp lại bối cảnh mỗi phiên, vẫn ra số
sai, vẫn mất chỉ dẫn sau hai giờ. Nên **viết prompt là bước thứ năm**, không phải bước đầu.

Trong CLI, bốn quyết định đó hiện ra thành flag:

```
claude -p "<prompt của người dùng>"  \
       --model <haiku|sonnet|opus>   \   <- quyết định 3
       --system-prompt "<vai + luật>" \   <- chỗ đặt phần "cố định"
       --disallowedTools "*"              <- quyết định 2 (tắt hết lớp năng lực)
```

---

## 2. Hai loại prompt — phân biệt cho rõ

| Loại | Trả lời câu hỏi | Vòng đời | Trong CLI |
|---|---|---|---|
| **System prompt** | Claude *là ai*, phải tuân theo *luật* gì | Cố định, lặp lại ở mọi lần gọi | `--system-prompt "..."` |
| **User prompt** | *Lần này* cần làm gì | Thay đổi theo từng lần | `-p "..."` |

Trên claude.ai, system prompt tương ứng với **standing instructions của Project**, còn
user prompt là tin nhắn bạn gõ. Đó là cùng một ý tưởng ở hai nơi khác nhau.

Nguyên tắc chia: **cái gì lần nào cũng giống nhau thì đưa vào system prompt.** Nếu bạn
thấy mình gõ lại cùng một đoạn yêu cầu định dạng mỗi lần, đoạn đó thuộc system prompt.

---

## 3. Cùng một ý ở ba nơi: claude.ai · CLI · API

Khi chuyển từ *dùng* Claude sang *lập trình với* Claude, cấu trúc không đổi — chỉ đổi tên.
Đây là một lần gọi API (SDK JavaScript/TypeScript):

```javascript
client.messages.create({
  model: "claude-sonnet-5",
  max_tokens: 1024,

  system: "Quy trình: 1) tra đơn trước... 2) ... 3) ...",   // <- quy trình, luật chơi

  tools: [                                                   // <- danh sách công cụ
    { name: "lookup_order",  description: "...", input_schema: {...} },
    { name: "create_refund", description: "...", input_schema: {...} },
  ],

  messages: [{ role: "user", content: "Tôi muốn hoàn tiền đơn #123" }]   // <- câu của khách
})
```

Đối chiếu ba nơi — mỗi hàng là **cùng một thứ**, gọi bằng ba cái tên:

| Vai trò | claude.ai | Claude CLI | API |
|---|---|---|---|
| Vai, luật chơi, quy trình | Project instructions | `--system-prompt` | `system` |
| Công cụ Claude được dùng | Bật/tắt Skills, Code Execution | `--disallowedTools` / `--tools` | `tools` |
| Câu của người dùng lần này | Tin nhắn bạn gõ | `-p "..."` | `messages` |
| Chọn model | Menu chọn model | `--model` | `model` |

Học được ở một cột là dùng được ở hai cột kia. `system` ở API chính là
*standing instructions* của Project, và cũng chính là `--system-prompt` ở CLI.

### `tools` cũng là prompt — điểm dễ bỏ qua nhất

Claude **không đọc được code của bạn**. Với mỗi công cụ, nó chỉ thấy ba thứ: `name`,
`description`, `input_schema`. Nó quyết định có gọi công cụ đó không, và gọi với tham số
gì, **hoàn toàn dựa trên mấy dòng chữ đó**.

Nên `description` không phải tài liệu cho người đọc — nó là prompt. So sánh:

```javascript
// Dở — Claude không biết khi nào nên gọi
{ name: "create_refund", description: "Hoàn tiền" }

// Tốt — nói rõ việc gì, khi nào, và điều kiện
{ name: "create_refund",
  description: "Tạo yêu cầu hoàn tiền cho một đơn hàng. Chỉ gọi sau khi đã dùng lookup_order và xác nhận đơn ở trạng thái 'delivered'. Không gọi cho đơn quá 30 ngày." }
```

Khi Claude "gọi sai công cụ" hay "không chịu gọi công cụ", chỗ cần sửa thường là
`description`, không phải `system`.

### Claude không tự chạy công cụ — có một vòng lặp

Đây là điều người mới hay hiểu sai: khai báo `tools` **không** làm Claude chạy được
`lookup_order`. Diễn biến thật:

1. Bạn gửi request kèm `tools`.
2. Claude trả về `stop_reason: "tool_use"` và một khối `tool_use` ghi: *tôi muốn gọi
   `lookup_order` với `{order_id: "123"}`*.
3. **Code của bạn** chạy hàm đó thật, lấy kết quả.
4. Bạn gửi request tiếp, kèm kết quả đó dưới dạng khối `tool_result`.
5. Claude đọc kết quả rồi trả lời khách — hoặc xin gọi công cụ tiếp, quay lại bước 3.

Vòng 2→3→4 lặp đến khi Claude xong việc. Đó chính là **agent loop**, và là khác biệt
giữa "gọi API một lần" và "xây một agent". `tools` là *bản khai báo*, không phải phần
thực thi — phần thực thi là code bạn viết.

(Ngoại lệ: có loại công cụ chạy ở phía Anthropic — web search, code execution — khai báo
xong là tự chạy, bạn không phải làm gì.)

### Hai tham số CLI không có

| Tham số | Vai trò |
|---|---|
| `max_tokens` | **Bắt buộc.** Giới hạn độ dài câu trả lời. Đặt thấp quá thì câu bị cắt giữa dòng và phải gọi lại — tốn hơn là đặt rộng. `1024` chỉ đủ cho câu trả lời ngắn |
| `model` | Phải là **chuỗi chính xác**, không có chuyện viết gần đúng |

Model id của thế hệ hiện tại:

| Model | id |
|---|---|
| Opus 5.5 | `claude-opus-5-5` |
| Sonnet 5.5 | `claude-sonnet-5-5` |
| Haiku 5.5 | `claude-haiku-5-5` |

Snippet ở trên dùng `claude-sonnet-5` — đó là phiên bản trước, vẫn chạy được. Lưu ý:
**đừng thêm hậu tố ngày** vào id (kiểu `claude-sonnet-5-5-20260401`); id đã đầy đủ như trên.

### Một chi tiết để dành cho sau

API đọc request theo thứ tự `tools` → `system` → `messages`. Thứ tự này quan trọng khi
dùng **prompt caching** (trả tiền ít hơn cho phần không đổi giữa các lần gọi): phần ổn
định phải đứng trước, phần thay đổi theo từng request đứng sau. Chưa cần lo lúc mới học,
nhưng biết trước thì sau này đỡ phải sắp xếp lại code.

---

## 4. Prompt số 1 — đóng vai help desk

```powershell
claude -p "Tôi không đăng nhập được dù đã đổi mật khẩu hôm qua." --model haiku --system-prompt "Bạn là nhân viên help desk của công ty ABC. Xưng 'em', gọi khách là 'anh/chị'. Trả lời đúng 3 bước đánh số. Câu cuối luôn là: 'Anh/chị cần em hỗ trợ thêm gì không ạ?'" --disallowedTools "*"
```

Mổ xẻ system prompt — bốn câu, mỗi câu làm một việc:

| Câu | Thành phần | Tác dụng |
|---|---|---|
| `Bạn là nhân viên help desk của công ty ABC.` | **Vai (role)** | Đặt bối cảnh và góc nhìn. Claude trả lời như người trong công ty, không như trợ lý chung |
| `Xưng 'em', gọi khách là 'anh/chị'.` | **Giọng điệu (tone)** | Ràng buộc đại từ — thứ rất dễ trôi nếu không nói rõ |
| `Trả lời đúng 3 bước đánh số.` | **Định dạng (format)** | Ràng buộc cấu trúc đầu ra, để kết quả dùng được mà không cần sửa |
| `Câu cuối luôn là: '...'` | **Ràng buộc cố định (constraint)** | Chốt một phần đầu ra thành bất biến |

Bốn thành phần này — **vai · giọng · định dạng · ràng buộc** — là bộ xương dùng được cho
mọi system prompt. Thiếu thành phần nào thì Claude tự quyết thành phần đó, và mỗi lần
quyết một kiểu.

### Điều quan sát được khi chạy hai lần

Hai câu trả lời **khác nhau về từ ngữ** nhưng **giống nhau về cấu trúc**: vẫn 3 bước, vẫn
đúng câu kết.

Đây chính là đặc tính số 1 của bài học: *câu trả lời thay đổi mỗi lần*. Generative AI sinh
đầu ra theo xác suất, không truy xuất từ cơ sở dữ liệu cố định. Nên:

> **System prompt ràng buộc được cấu trúc, không ràng buộc được từng chữ.**

Hệ quả thực tế: đừng viết prompt kỳ vọng một câu trả lời duy nhất. Hãy viết prompt sao cho
*mọi* câu trả lời khả dĩ đều dùng được. Và luôn giữ bước review — bài học nói rõ review là
**bắt buộc**, không phải tùy chọn.

---

## 5. Prompt số 2 — review code qua pipe

```powershell
Get-Content add.js | claude -p "Review this code:" --model sonnet --system-prompt "You are a terse senior code reviewer. Give feedback in one paragraph." --disallowedTools "*"
```

Điểm mới ở đây: **tách chỉ thị khỏi dữ liệu.**

- `Get-Content add.js |` đẩy **dữ liệu** (nội dung file) vào Claude
- `-p "Review this code:"` là **chỉ thị** (làm gì với dữ liệu đó)
- `--system-prompt "..."` là **luật** (trả lời ngắn gọn, một đoạn, giọng senior reviewer)

Ba thứ này ở ba chỗ riêng. Đừng nhồi hết vào một chuỗi — tách ra thì đổi dữ liệu mà không
phải viết lại prompt, và đó là cách biến prompt thành thứ chạy được trong script.

System prompt ở đây chỉ hai cụm nhưng mỗi cụm có lý do:

| Cụm | Tác dụng |
|---|---|
| `terse` | Chặn thói viết dài. Không nói thì Claude thường trả về danh sách gạch đầu dòng dài |
| `senior code reviewer` | Đặt mức độ khắt khe. "Junior" sẽ nhận xét khác |
| `in one paragraph` | Định dạng — đầu ra gọn, nhúng được vào chỗ khác |

### Tại sao `sonnet` ở đây mà `haiku` ở bài 1

Theo logic chọn model của bài học:

- Bài 1 là **việc theo khuôn mẫu** — đã cho sẵn vai, giọng, số bước, câu kết. Claude gần
  như chỉ điền vào khung. → **Haiku** (nhanh, tiết kiệm, đủ dùng).
- Bài 2 cần **đọc code và suy luận** rằng `a - b` không khớp với tên hàm `add`. Đây là
  phán đoán, không phải điền khung. → **Sonnet**.

Nhắc lại logic gốc: *bắt đầu với Sonnet; phức tạp hơn → Opus; nhiều và có cấu trúc → Haiku.*

---

## 6. Vì sao chặn hết tool khi học prompt

`--disallowedTools "*"` chặn mọi công cụ: Claude không đọc file, không chạy lệnh, không
tìm web. Chỉ được viết chữ.

Lý do không phải vì tool xấu, mà vì **đang học prompt thì cần cô lập biến**. Để tool bật
thì Claude có thể tự đi đọc thư mục, tự chạy lệnh, và bạn không còn biết kết quả tốt lên là
nhờ prompt hay nhờ nó mò được thông tin ở đâu đó. Chặn tool làm kết quả **gọn và lặp lại
được**, để so sánh được prompt A với prompt B.

Nối với bài học: đây là *quyết định 2 — lớp năng lực*, đặt về mức không bật gì. Khi làm
việc thật thì ngược lại — có con số nào sẽ được báo cáo là phải bật Code Execution, đừng
để Claude "tính nhẩm".

---

## 7. Năm đặc tính của Claude và ảnh hưởng lên cách viết prompt

| Đặc tính | Ảnh hưởng lên prompt |
|---|---|
| Câu trả lời thay đổi mỗi lần | Ràng buộc **cấu trúc** (số bước, định dạng, câu kết), đừng kỳ vọng từng chữ. Luôn có bước review |
| Giọng tự tin ≠ chính xác | Prompt nên yêu cầu nêu nguồn hoặc nêu rõ chỗ không chắc. Trôi chảy không nói gì về đúng sai |
| Context là một ngân sách | Chỉ dẫn quan trọng đặt ở system prompt / Project instructions, không chỉ gõ một lần ở đầu phiên rồi hy vọng nó còn |
| Kiến thức có mốc cắt | Prompt về tin tức, quy định, giá cả thì phải kèm nguồn hiện hành hoặc bật web search / Research |
| Quy trình đã cấu hình vẫn cho kết quả khác nhau | Skill viết kỹ đến đâu vẫn phải kiểm đầu ra |

Đặc tính số 3 đáng chú ý nhất với người mới: khi Claude "quên" chỉ dẫn sau một hai giờ, đó
**không phải** lỗi prompt. Đó là suy giảm context. Cách xử lý của bài học là
**Restart · Summarize · Persist** — mở phiên mới kèm bản tóm tắt, chứ không phải nhắc lại
chỉ dẫn hay đổi model.

---

## 8. Khung viết system prompt — dùng lại được

```
[VAI]        Bạn là <chức danh> của <tổ chức/bối cảnh>.
[GIỌNG]      <Cách xưng hô, mức độ trang trọng, ngôn ngữ>.
[ĐỊNH DẠNG]  <Cấu trúc đầu ra: số bước, độ dài, bảng/đoạn/danh sách>.
[RÀNG BUỘC]  <Điều luôn phải có, điều không được làm>.
```

Ví dụ điền đủ bốn ô:

```
Bạn là chuyên viên phân tích tài chính của một công ty sản xuất.
Viết tiếng Việt, trang trọng, không dùng từ chuyên môn không cần thiết.
Trả về một bảng Markdown 3 cột: Chỉ số | Giá trị | Nhận xét.
Nếu một con số không suy ra được từ dữ liệu đã cho, ghi "không đủ dữ liệu",
tuyệt đối không đoán.
```

Câu cuối là loại ràng buộc nên có ở mọi prompt làm việc với số: nó cho Claude một đường
thoát hợp lệ, thay vì buộc nó phải sinh ra một con số nghe hợp lý.

---

## 9. Mẫu copy nhanh

```powershell
# Đóng vai, ràng buộc định dạng, chặn tool
claude -p "<việc cần làm lần này>" --model haiku --system-prompt "Bạn là <vai>. <giọng>. <định dạng>. <ràng buộc>." --disallowedTools "*"

# Đưa dữ liệu từ file vào, chỉ thị để riêng
Get-Content <file> | claude -p "<chỉ thị>" --model sonnet --system-prompt "<luật>" --disallowedTools "*"

# So sánh hai prompt trên cùng dữ liệu: chỉ đổi --system-prompt, giữ nguyên mọi thứ còn lại
```

---

## 10. Checklist trước khi gõ prompt

- [ ] Việc này lặp lại không? Nếu có → Project / system prompt, đừng gõ lại mỗi lần
- [ ] Có con số nào sẽ được dùng hoặc báo cáo? Nếu có → Code Execution, không để Claude tính nhẩm
- [ ] Thông tin cần có mới hơn mốc huấn luyện? Nếu có → kèm nguồn, hoặc web search / Research
- [ ] Model đã đúng tầng chưa? Mặc định Sonnet; khuôn mẫu + khối lượng lớn → Haiku; phán đoán tinh tế → Opus
- [ ] System prompt đã có đủ **vai · giọng · định dạng · ràng buộc** chưa?
- [ ] Đã có đường thoát cho trường hợp thiếu dữ liệu chưa? ("ghi không đủ dữ liệu, đừng đoán")
- [ ] Nếu có khai báo `tools`: `description` đã nói rõ **khi nào** gọi và điều kiện chưa?
- [ ] Ai review đầu ra? Bước review là bắt buộc, không phải tùy chọn

---

## Nguồn

Tổng hợp từ [03-claude-platform-foundations.docx](../reference/03-claude-platform-foundations.docx)
(Claude Platform & Model Foundations · Associate · Module 1), các lệnh đã chạy thật trong
buổi thực hành ngày 6/12/2026, và một snippet gọi API (phần 3). Module 2 của khóa là
*Prompting* — khi học đến đó thì bổ sung tiếp vào file này.

Model id và giá cả thay đổi theo thời gian; phần 3 ghi theo trạng thái tháng 12/2026.
Khi code thật thì tra lại tài liệu hiện hành của Anthropic.
