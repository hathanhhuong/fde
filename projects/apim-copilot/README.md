# apim-copilot

Sản phẩm demo: một *API Platform Copilot* cho Azure API Management. Nhận nhu cầu dữ liệu bằng ngôn ngữ tự nhiên, **trước tiên cố gắng không build gì cả** (tra catalog, hoặc nói rằng API không phải dạng giao hàng phù hợp), và nếu thật sự cần build thì thực thi toàn bộ chuỗi data→API trên Azure qua MCP — với con người ở lại đúng vai **người xét** thay vì người gõ.

Bối cảnh giả định: một **team nền tảng 2–3 người** làm hết mọi việc, phục vụ consumer ở ngoài team. Không phải 4–5 team hand-off. Điều đó đổi bản chất bài toán — xem brainstorm §1.

## Trạng thái

**Chưa có code.** Đang ở giai đoạn thiết kế. Ba tài liệu dưới đây là toàn bộ nội dung hiện tại.

| Tài liệu | Nội dung |
|---|---|
| [docs/01-brainstorm.md](docs/01-brainstorm.md) | Bài toán, 12 vấn đề, 6 nguyên tắc thiết kế, luồng 3 gate, chi tiết Azure từng bước, **6 position ban đầu đã bị bác bỏ** |
| [docs/02-requirements.md](docs/02-requirements.md) | ~90 FR/NFR có ID + tiêu chí nghiệm thu, out-of-scope kèm lý do, 10 acceptance criteria, truy vết vấn đề→yêu cầu |
| [docs/03-plan.md](docs/03-plan.md) | WBS 38 task / 14 ngày, 5 milestone, risk register, runbook trước demo, **thang cắt** khi trượt tiến độ |

Khi ba tài liệu lệch nhau: 02 và 03 thắng 01. Xem bảng quyền hạn ở đầu 01.

## Cần gì để chạy (khi đã có code)

Chưa chạy được. Dưới đây là những thứ sẽ cần, ghi lại từ Phase 0 của plan:

- **Azure sandbox** có quyền tạo resource, với budget và biết chu kỳ auto-reset
- **Azure Databricks + Unity Catalog** — và lưu ý: quyền ARM đưa bạn tới workspace, `GRANT USE CATALOG / USE SCHEMA / SELECT` mới đưa bạn tới data. Hai hệ thống quyền khác nhau
- **Pre-provisioned fleet**: APIM StandardV2, Cosmos DB account, Function App (Premium always-on), serverless SQL warehouse. Account-level resource tạo chậm (APIM classic 30–45 phút) nên chúng được pre-warm; agent chỉ tạo job-level resource
- **Azure Communication Services** với Azure-managed domain (không cần DNS)
- **Entra ID**: user-assigned managed identity per component; federated credential cho applier
- Python + `sqlglot`, `pytest`, `numpy`

Mọi secret qua `.env` (xem [../../.env.example](../../.env.example)), không commit.

## Hai điều đáng biết trước khi đọc code

1. **Không tồn tại tool approve.** Agent chỉ tạo pending gate request và đọc state. Approval đến qua endpoint riêng với auth riêng. Đó là tuyến phòng thủ chính chống prompt injection qua column comment của Unity Catalog.
2. **Động từ ghi duy nhất của agent là `apply_bundle(id)`.** Mọi tool apply tạo/sửa Azure resource chỉ nhận `bundle_id` — không nhận resource name tự do. LLM không bao giờ sinh resource name, resource ID, connection string hay ARM path.
