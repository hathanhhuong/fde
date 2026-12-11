# APIM Copilot — Plan thực thi

Nguồn: [01-brainstorm.md](01-brainstorm.md) (bài toán, vấn đề, giải pháp) · [02-requirements.md](02-requirements.md) (FR/NFR/AC có ID).

- **Ngân sách**: ~14 ngày part-time, ~3–3.5h/ngày ⇒ **~45h khả dụng**. WBS dưới đây cộng lại **~51h** → đã quá ~6h. Đó là chủ ý: §6 là **thang cắt** theo thứ tự, dùng khi trượt tiến độ. Kế hoạch không có thang cắt là kế hoạch sẽ hy sinh phần quan trọng nhất vào ngày 13.
- **Nguyên tắc sắp thứ tự**: rủi ro tích hợp cao nhất làm **trước**, không phải kiến trúc đẹp nhất làm trước. Nếu quyền Unity Catalog hoặc Azure Policy chặn bạn, phải biết **ngày 2**, không phải ngày 11.
- Cột `FR` trỏ về yêu cầu mà task đó giao.

---

## 1. Milestone

| # | Tên | Xong ngày | Nghiệm thu | Giá trị nếu phải dừng ở đây |
|---|---|---|---|---|
| **M0** | Spike tích hợp xanh | 2 | 5 script smoke in ra resource ID thật | Biết được bài toán có làm được trên sandbox này không |
| **M1** | Đường reuse end-to-end | 8 | AC-1, AC-2, AC-3 | **Đã là một demo đứng được một mình** — "việc đầu tiên hệ thống làm là cố gắng không build gì cả" |
| **M2** | Đường build end-to-end | 11 | AC-4, AC-8 | Demo đầy đủ năng lực agentic + gate |
| **M3** | Đường fail + evidence | 12 | AC-5, AC-6, AC-7, AC-10 | **Chứng minh guardrail tồn tại** — phần ghi điểm cao nhất |
| **M4** | Sẵn sàng trình bày | 14 | Rehearse 3 lần + replay fallback + 1-page note | — |

M1 là điểm an toàn quan trọng nhất: nếu ngày 11 có sự cố, bạn vẫn còn một demo hoàn chỉnh để trình bày.

---

## 2. Work breakdown

### Phase 0 — Spike tích hợp · ngày 1–2 · ~8h

**Mục đích không phải viết code dùng được. Mục đích là chứng minh từng write call thật chạy được, bằng script 10 dòng.** Rủi ro cao nhất, làm trước.

| ID | Task | h | Dep | FR | Definition of done |
|---|---|---|---|---|---|
| T-01 | Sandbox access, budget, kiểm Azure Policy (chặn public endpoint? bắt buộc tag?) | 1 | — | NFR-COST-01 | Trả lời được Q3, Q5 trong requirements |
| T-02 | Entra app + user-assigned MI + **`GRANT USE CATALOG / USE SCHEMA / SELECT` trên UC** | 2 | T-01 | NFR-SEC-03 | SP query được một bảng UC. Trả lời Q6 |
| T-03 | Pre-warm fleet: APIM **StandardV2**, Cosmos account, Function App Premium always-on, serverless SQL warehouse | 2 | T-01 | NFR-PERF-02 | 4 resource tồn tại, ghi lại resource ID vào `infra/fleet.md` |
| T-04 | Smoke: Databricks SQL statement qua REST | 0.5 | T-02 | — | In ra row count thật |
| T-05 | Smoke: Cosmos write + read **qua managed identity**, `disableLocalAuth=true` | 1 | T-03 | NFR-SEC-02 | Ghi/đọc được, không có key ở đâu |
| T-06 | Smoke: zip deploy một route vào Function App có sẵn | 0.5 | T-03 | FR-BLD-07 | `curl` vào route trả 200 |
| T-07 | Smoke: APIM **import-as-revision** + promote | 1 | T-03 | FR-BLD-08 | Revision tồn tại, promote đổi được traffic |
| T-08 | Smoke: ACS email (Azure-managed domain, không cần DNS) | 0.5 | T-01 | — | Mail tới mailbox của bạn |

> **Cổng M0:** cả 5 smoke script in ra resource ID thật. Nếu một cái bị chặn → **dừng, replan ngay**, đừng đi tiếp Phase 1. Thứ hay chặn nhất theo kinh nghiệm: T-02 (quyền UC tách biệt với ARM RBAC) và T-01 (Azure Policy của sandbox corporate).

### Phase 1 — Blackboard & state · ngày 3–4 · ~7h

| ID | Task | h | Dep | FR | Definition of done |
|---|---|---|---|---|---|
| T-09 | Blackboard schema `S0_intent … S11_notify` + JSON Schema validation | 2 | — | FR-STA-01 | Mọi slice validate được; schema là file |
| T-10 | Provenance per field (`produced_by`, `inputs_hash`, `approved_by/at`) | 1 | T-09 | FR-STA-02 | Mọi field có provenance; LLM-authored phân biệt được bằng máy |
| T-11 | State machine + persistence + ETag optimistic concurrency + `resume` | 2 | T-09 | FR-STA-06 | Kill process giữa job → resume đúng chỗ, không chạy lại step đã xong |
| T-12 | Receipt contract + applier skeleton (process/identity riêng) | 2 | T-11 | FR-STA-05 | Receipt là JSON có schema; **không** code path nào parse log bằng LLM |

### Phase 2 — Rule engine · ngày 5–6 · ~7h

| ID | Task | h | Dep | FR | Definition of done |
|---|---|---|---|---|---|
| T-13 | Rule engine + verdict model (BLOCK / REQUIRE_APPROVAL / WARN) + override có log | 1.5 | T-09 | NFR-DET-01 | Chạy 2 lần → verdict giống hệt, cùng thứ tự |
| T-14 | **8 rule + fixture + pytest**: R-SQL-001, R-SQL-002, R-PII-001, R-GOV-002, R-GOV-003, R-COST-002, R-API-001, R-GATE-001 | 4 | T-13 | FR-EVL-04 | Mỗi rule ≥1 case pass + ≥1 case BLOCK. `pytest rules/` xanh |
| T-15 | sqlglot AST validator (allow-list, không DDL ngoài scratch, không `SELECT *`, không UDF, không external write) | 1.5 | T-13 | FR-BLD-02 | Test từng mệnh đề. **Không dùng regex thay AST** |

> 15 rule không test kém hơn 8 rule có test. Đừng thêm rule ở phase này.

### Phase 3 — Catalog + reuse + glossary · ngày 7–8 · ~8h → **M1**

| ID | Task | h | Dep | FR | Definition of done |
|---|---|---|---|---|---|
| T-16 | `catalog-mcp`: read tools trên UC (`information_schema`, tags, `DESCRIBE HISTORY`, profile) + **masked sample** + nhãn untrusted | 2 | T-02 | FR-CAT-09/10, FR-INT-03 | Sample không bao giờ raw; comment trả về có delimiter + nhãn |
| T-17 | Catalog store + seed 5–10 API + embedding trên **canonical intent JSON** + numpy cosine | 2 | T-09 | FR-CAT-02 | Top-3 recall ≥ 0.8 trên 5 truy vấn NL. Không embed prose |
| T-18 | **Field-level diff** candidate vs parsed intent | 1.5 | T-17 | FR-CAT-06 | "daily net revenue excluding returns" vs "daily revenue" → nêu rõ thiếu `exclude_returns` |
| T-19 | **Glossary** table + lookup-before-LLM + persist khi confirm G1 | 1 | T-16 | FR-GLO-01/02 | Request thứ hai dùng cùng term → log không có LLM call cho term đó |
| T-20 | Intake: NL → canonical intent + **routing decision table** (6 enum) | 1.5 | T-13 | FR-INT-01/04/05 | Cùng intent luôn ra cùng route; REJECT có `reason_code` + tên cột thiếu |

> **M1 — AC-1, AC-2, AC-3 pass.** Dừng được ở đây và vẫn có demo.

### Phase 4 — Build path + gate · ngày 9–11 · ~13h → **M2**

| ID | Task | h | Dep | FR | Definition of done |
|---|---|---|---|---|---|
| T-21 | Contract generator: OpenAPI + output schema + **contract tests executable** | 2 | T-20 | FR-CON-01/02 | Cùng một file test, cùng hash, chạy ở cả S5 và smoke |
| T-22 | **Gate service out-of-band** + HMAC signed plan bundle + re-verify precondition + canonicalization | 3 | T-11 | FR-GTE-02/03/04/05/06 | Không có tool `approve_*` trong registry. Đổi schema sau approve → apply từ chối |
| T-23 | **G2: 1 bundle 4 section, 1 nút** + auto-approve theo policy | 2 | T-22 | FR-GTE-08/12/13/14 | Request low-risk → G2 không hỏi người. G2 không tạo được khi `dry_run`/`dq` trống |
| T-24 | SQL gen → `EXPLAIN` → `DESCRIBE QUERY` → `dry_run(100)` → materialize `scratch_<job>` | 2 | T-15 | FR-BLD-01/03, FR-CON-05 | R-SQL-002 BLOCK khi schema lệch một cột |
| T-25 | **Mock-first**: APIM import revision + policy `mock-response` từ contract | 1 | T-07, T-21 | FR-BLD-04 | ≤2 phút sau G1, `curl` vào revision URL trả mock đúng schema |
| T-26 | Serving: decision table + provision container (tag-scoped) + **upsert load** + reconcile | 2 | T-05 | FR-BLD-05/06 | Load 2 lần → row count không đổi. Decision table là file có test |
| T-27 | Route manifest deploy + `set-backend` + promote revision | 1.5 | T-06, T-25 | FR-BLD-07/08 | Promote đổi traffic; rollback = set revision cũ, tức thì |
| T-28 | Schedule qua **Databricks Jobs** (thay ADF) | 1 | T-04 | W-01 | Job schedule tồn tại, để `paused` tới G3 |
| T-29 | ACS notify + `idempotency_key` + recipient allow-list | 0.5 | T-08 | FR-CON-01 | Gửi 2 lần cùng key → chỉ 1 mail |

> **M2 — AC-4, AC-8 pass.**

### Phase 5 — Failure & evidence · ngày 12 · ~5h → **M3**

| ID | Task | h | Dep | FR | Definition of done |
|---|---|---|---|---|---|
| T-30 | Write-ahead resource ledger + compensator khai báo trước + **quarantine sequence** | 2 | T-26 | FR-FAL-01/02/03 | Ép fail → đủ 5 tác động; Cosmos `defaultTtl=7d`; evidence còn nguyên |
| T-31 | Janitor timer, idempotent, **xoá theo tag** | 1 | T-30 | FR-FAL-04/05 | Chạy 2 lần không lỗi. Xoá tag thủ công → compensator từ chối |
| T-32 | Reconcile-don't-recreate khi retry | 1 | T-30 | FR-FAL-07 | Chạy lại cùng request → không bộ resource thứ hai |
| T-33 | **Evidence pack** export + signature (9 mục) | 1 | T-22 | FR-AUD-01/02/03 | Verify được signature; trace 1-click từ endpoint về nguồn |

> **M3 — AC-5, AC-6, AC-7, AC-10 pass.** Đây là phase ghi điểm cao nhất. Không cắt.

### Phase 6 — UI · ngày 13 · ~3.5h

| ID | Task | h | Dep | FR | Definition of done |
|---|---|---|---|---|---|
| T-34 | Catalog list/detail + OpenAPI + try-it-out qua APIM + copy curl (**không mint key**) | 2 | T-17 | FR-CAT-03/04/05 | Try-it-out gọi thật; API không tag `safe_to_probe` bị từ chối |
| T-35 | Job view: blackboard với **field LLM-authored tô màu riêng** + stream tiến trình | 1.5 | T-10 | FR-STA-02, NFR-OBS-01 | Quan sát được trong lúc leg chậm chạy. Không dead air |

> **Đừng build portal.** Azure Portal ở màn hình thứ hai có giá trị hơn 2 ngày UI.

### Phase 7 — Evals + rehearse · ngày 14 · ~4h → **M4**

| ID | Task | h | Dep | FR | Definition of done |
|---|---|---|---|---|---|
| T-36 | **Eval set 15–25** + runner + 3 adversarial case (term ambiguous, PII phải bị chặn, **injection trong column comment**) | 2 | T-14 | FR-EVL-01/02/03 | Báo được: intent exact-match, mapping precision, rule determinism = 100% |
| T-37 | Rehearse 3 lần + **record replay fallback** từ một run thật | 1 | M3 | — | Có receipt thật, timestamp thật, resource ID thật để phát lại |
| T-38 | 1-page architecture note + **"đã cắt gì và vì sao"** | 1 | — | — | `02-architecture.md`, `04-what-i-cut.md` |

---

## 3. Thứ tự demo và lý do

Trình theo độ rẻ tăng dần, để người xem hiểu mô hình trước khi vào đường dài:

```
AC-1 reuse (10s)  →  AC-2 reject (15s)  →  AC-3 not-an-API (15s)
   └→ land luận điểm mạnh nhất ở giây thứ 10
AC-5 PII bị chặn ở G2  →  sửa request  →  chạy lại
   └→ chứng minh guardrail là thật, không phải slide
AC-4 build đầy đủ (6–15 phút, G2 auto-approve)
   └→ trong lúc chờ: stream rule eval, signed bundle, blackboard tô màu
AC-7 chạy lại → reconcile (15s)
AC-10 export evidence pack
```

**AC-5 phải diễn trước AC-4.** Một demo mà hệ thống chưa bao giờ từ chối gì cả thì không chứng minh được guardrail tồn tại — và nếu để cuối, bạn sẽ hết thời gian đúng lúc tới nó.

---

## 4. Risk register

| # | Rủi ro | Dấu hiệu | Phòng ngừa | Dự phòng |
|---|---|---|---|---|
| R1 | **Quyền UC tách biệt với ARM RBAC** → SP vào được workspace nhưng không đọc được data | T-02 fail | Làm ngày 1. ARM RBAC ≠ UC privilege | Xin `SELECT` trên đúng một schema; thu hẹp scope demo về 1 bảng |
| R2 | **Azure Policy sandbox** chặn public endpoint / bắt buộc tag | T-01, T-06 fail | Kiểm ngày 1 | Function App sau VNet + nói rõ đây là demo compromise |
| R3 | **APIM create chậm** (classic 30–45 phút) | T-03 treo | Dùng **StandardV2**; pre-provision | Nếu không tạo được V2: tạo classic từ đêm trước |
| R4 | Databricks cluster cold start 5–7 phút phá wall-clock | AC-4 > 20 phút | **Serverless SQL warehouse**, sinh SQL không sinh PySpark | Pre-warm warehouse 10 phút trước demo |
| R5 | ACS domain / Entra admin consent cần quyền admin | T-08 fail | Azure-managed domain, không cần DNS | Thay mail bằng webhook + show payload |
| R6 | **Sandbox auto-reset** mất fleet giữa tuần | Resource biến mất | Biết chu kỳ reset ở T-01; script pre-warm idempotent | `infra/prewarm.sh` chạy lại trong 20 phút |
| R7 | **Network/VPN** — demo qua wifi hội trường không vào được sandbox | Trivial và fatal | Test từ mạng khác trước ngày 14 | Replay mode (T-37) |
| R8 | Trượt tiến độ ở Phase 4 | Hết ngày 11 mà AC-4 chưa pass | M1 đã an toàn từ ngày 8 | Dùng **thang cắt §6** theo thứ tự, không cắt ngẫu nhiên |
| R9 | Cosmos region capacity cho serverless | T-03 fail | Kiểm `Microsoft.Capacity` ngày 1 | Đổi region hoặc provisioned throughput nhỏ |
| R10 | Rule engine phình ra, ăn hết Phase 3 | T-14 quá 5h | **Đóng băng ở 8 rule.** Rule thứ 9 là scope creep | Cắt về 6 rule, giữ đủ test |

---

## 5. Runbook trước demo

**Đêm trước (~30 phút, phần lớn là chờ):**
1. `infra/prewarm.sh` — xác nhận APIM StandardV2, Cosmos account, Function App Premium always-on, SQL warehouse.
2. Chạy một job thật đầy đủ → (a) catalog có entry cho AC-1, (b) sinh receipt cho replay fallback T-37.
3. `pytest rules/` + `python evals/run.py` → ghi lại số để nói trong buổi demo.
4. 5 script smoke Phase 0 → xác nhận chưa có gì rơi.
5. Export một evidence pack mẫu, mở sẵn.

**30 phút trước:**
6. Warm SQL warehouse (một query rỗng).
7. Warm Function App (một request).
8. Mở sẵn Azure Portal ở màn hình thứ hai: Cosmos container, APIM revisions, Databricks job runs.
9. Test mạng từ đúng chỗ sẽ demo.
10. Mở sẵn replay mode, kiểm nó phát được.

---

## 6. Thang cắt — dùng khi trượt tiến độ

Cắt **theo đúng thứ tự này**, từ trên xuống. Thứ tự quan trọng hơn danh sách: nó đảm bảo thứ bị hy sinh là thứ ít tốn luận điểm nhất.

| Thứ tự | Cắt gì | Mất gì | Vẫn còn gì |
|---|---|---|---|
| 1 | T-35 live stream → refresh tĩnh | NFR-OBS-01, demo có dead air | Blackboard vẫn tô màu field LLM |
| 2 | T-28 Databricks Jobs **chạy** → chỉ show definition | Chứng minh schedule | Nói "trigger definition reversible ở G2, start irreversible ở G3" |
| 3 | T-31 janitor → compensate thủ công | FR-FAL-05 | **Giữ quarantine T-30** — đó mới là luận điểm |
| 4 | T-34 try-it-out → chỉ copy curl | FR-CAT-04 | Catalog vẫn đọc được, curl vẫn chạy được |
| 5 | T-26 reconcile → chỉ count | Một nửa FR-BLD-06 | Upsert vẫn idempotent |
| 6 | T-18 field-level diff → similarity + ghi chú tay | **Làm yếu AC-1 đáng kể** | Phương án cuối. Nói rõ là đã cắt |

**Không bao giờ cắt** — mỗi cái dưới đây là một luận điểm, không phải một tính năng:

| Task | Vì |
|---|---|
| T-14 rule + fixture + test | "15 rule không test kém hơn 8 rule có test" — không có test thì không có luận điểm |
| T-22 gate service out-of-band | **Không tồn tại tool approve** là câu trả lời cho P10 |
| T-23 evidence-trước-G2 + auto-approve | Là câu trả lời cho P7 và P8 — hai vấn đề đặc trưng nhất của team nhỏ |
| T-19 glossary | Thành phần duy nhất giải P11 (bus factor) |
| T-30 quarantine | Chứng minh freeze-không-delete, và cùng trục với NT1 |
| T-33 evidence pack | ~1h work, giá trị không tương xứng theo hướng tốt |
| T-36 adversarial eval | Biến "tôi vibe một con agent" thành "tôi engineer một con agent" |

---

## 7. Phụ thuộc cần giải trước ngày 3

Sao lại từ [02-requirements.md §7](02-requirements.md). Mỗi cái chặn một phase.

| # | Câu hỏi | Chặn | Hạn |
|---|---|---|---|
| Q1 | Bảng UC nào làm nguồn? Có tag PII thật chưa? | T-16, T-24, AC-5 | ngày 2 |
| Q2 | Ai đóng vai **requester** để FR-GTE-09 không phải override? | T-22, AC-4 | ngày 8 |
| Q3 | Budget sandbox bao nhiêu, auto-reset khi nào? | T-01, T-03, R6 | ngày 1 |
| Q4 | Demo có **bắt buộc thấy ADF** không, hay Databricks Jobs là đủ? | T-28, W-01 | ngày 8 |
| Q5 | Azure Policy có chặn public endpoint / bắt buộc tag? | toàn Phase 4 | **ngày 1** |
| Q6 | SP đã `GRANT USE CATALOG/SCHEMA/SELECT` trên UC chưa? | toàn Phase 3–4 | **ngày 1** |

Q5 và Q6 là hai thứ hay chặn nhất. Chúng là nội dung của T-01 và T-02 — tức ngày đầu tiên.
