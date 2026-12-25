# SDD 管理機制

## 1. 流程

Requirements → Specification → Architecture → Implementation Plan → **Owner Approval** → Development → Verification → Acceptance → Release

| 階段 | 產出 | 完成條件 |
|---|---|---|
| Requirements | [REQUIREMENTS.md](REQUIREMENTS.md) 的條目 | 有唯一 ID、來源、驗收標準、測試方法 |
| Specification | `docs/specs/` | 每段規格引用需求 ID |
| Architecture | `docs/architecture/` | 決定及理由已記錄，並引用需求 ID |
| Implementation Plan | `docs/plans/` | 每項工作引用需求 ID |
| Owner Approval | 需求狀態改為 `APPROVED`，記錄日期 | Owner 明確批准 |
| Development | `game/`、`web/`、`tests/` | 只實作 `APPROVED` 的需求 |
| Verification | `../evidence/` 的實際證據 | 按測試方法執行，結果已記錄 |
| Acceptance | `docs/reports/` | Owner 驗收 |
| Release | `../builds/`、`../exports/` | 另需 Owner 批准 |

## 2. 唯一 ID

| 類別 | 格式 |
|---|---|
| 需求 | `PG-REQ-001` |
| 假設 | `PG-ASM-001` |
| 測試 | `PG-TST-001` |
| 證據 | `PG-EVD-001` |

ID 一經使用不可重用；取消的項目保留並標示 `REJECTED`。

## 3. 需求狀態

`DRAFT` → `PENDING_OWNER` → `APPROVED` → `IMPLEMENTED` → `VERIFIED` → `ACCEPTED`，或 `REJECTED`

- 只有 Owner 可以令需求成為 `APPROVED` 或 `ACCEPTED`。
- 已批准的需求如要更改，須返回 `PENDING_OWNER`。
- 沒有證據 ID 不得標示 `VERIFIED`。

## 4. 假設

規格未寫明的內容一律登記為 `PG-ASM`，並詢問 Owner。未經 Owner 批准，不得當作正式規格，亦不得據此實作。獲批准後轉為需求。

## 5. 核對結果

- **PASS**：已實際執行，並有證據。
- **FAIL**：已執行，但不符合驗收標準。
- **BLOCKED**：因欠缺條件而未能執行，須寫明原因。
