# 需求、測試及證據追蹤矩陣

規則見 [SDD-PROCESS.md](SDD-PROCESS.md)。需求內容及驗收標準以 [SDD v1.1](PassGuard-SDD-v1.1.md) 為準；測試定義見 [F 附件](../plans/PHASE-1-F-MILESTONES-AND-TESTS.md)及 [Web 測試方案](../plans/WEB-TEST-PLAN.md)。

結果只可為 PASS、FAIL、NOT TESTED、BLOCKED、UNVERIFIED。PASS 只用於驗收環境已實測的項目；只在 Mac 測過的寫 UNVERIFIED。

| 需求 | 測試 | 依據 | 證據 | 結果 |
|---|---|---|---|---|
| PG-REQ-001 | T08、真機 | v0.9 | — | NOT TESTED |
| PG-REQ-002 | 真機 | v0.9 | — | NOT TESTED |
| PG-REQ-003 | 截圖 | DEC-009、v0.9 p18 | — | NOT TESTED |
| PG-REQ-004 | T09、V07 | DEC-001 | — | NOT TESTED |
| PG-REQ-005 | T10 | DEC-001 | — | NOT TESTED |
| PG-REQ-006 | T01、T11 | v0.9 | — | NOT TESTED |
| PG-REQ-007 | 資料驗證 | v0.9 | — | NOT TESTED |
| PG-REQ-008 | P01、T02 | DEC-002 | — | NOT TESTED |
| PG-REQ-009 | T12 | DEC-002 | — | NOT TESTED |
| PG-REQ-010 | T02、單元 | DEC-002 | — | NOT TESTED |
| PG-REQ-011 | T05、T12 | DEC-002 | — | NOT TESTED |
| PG-REQ-012 | T01、T02 | v0.9 | — | NOT TESTED |
| PG-REQ-013 | T15 | DEC-006 | — | NOT TESTED |
| PG-REQ-020 | T08 | v0.9 | — | NOT TESTED |
| PG-REQ-021 | T07、資料驗證 | DEC-007 | — | NOT TESTED |
| PG-REQ-022 | T07 | v0.9 | — | NOT TESTED |
| PG-REQ-023 | 單元 | v0.9 p9 | — | NOT TESTED |
| PG-REQ-024 | T03 | v0.9 | — | NOT TESTED |
| PG-REQ-025 | T05 | v0.9 | — | NOT TESTED |
| PG-REQ-030 | 單元、T03 | v0.9 | — | NOT TESTED |
| PG-REQ-031 | T13 | v0.9 p10 | — | NOT TESTED |
| PG-REQ-034 | 單元 | v0.9 | — | NOT TESTED |
| PG-REQ-040 | 單元 | v0.9 | — | NOT TESTED |
| PG-REQ-041 | T04 | v0.9 | — | NOT TESTED |
| PG-REQ-042 | T04 | DEC-002 | — | NOT TESTED |
| PG-REQ-044 | T06、V04 | v0.9 p12 | — | NOT TESTED |
| PG-REQ-050 | 單元 | v0.9 p15 | — | NOT TESTED |
| PG-REQ-053 | T14 | v0.9 | — | NOT TESTED |
| PG-REQ-055 | T14 | DEC-004 | — | NOT TESTED |
| PG-REQ-060 | V01–V07 | DEC-009、M0 指令 §6 | EVD-027 至 032、040、041 | UNVERIFIED（待 Owner 評分） |
| PG-REQ-061 | 素材登記 | v0.9 | [素材登記](../assets/ASSET-REGISTER.md) | UNVERIFIED |
| PG-REQ-062 | P02 | DEC-003 | EVD-050：iPhone Safari 160 人 P95 51 ms、變慢後 20.5 fps | **FAIL** |
| PG-REQ-063 | V01–V05 | v0.9 p17、p20 | — | NOT TESTED |
| PG-REQ-064 | 真機 | v0.9 | — | NOT TESTED |
| PG-REQ-065 | M0 | M0 指令 | — | BLOCKED |
| PG-REQ-070 | T08 | v0.9 | EVD-033 | UNVERIFIED |
| PG-REQ-071 | T08 | v0.9 | EVD-033；EVD-041 原生與 Web 同刻戰況一致 | UNVERIFIED |
| PG-REQ-072 | T08 | v0.9 | — | NOT TESTED |
| PG-REQ-073 | 真機 | v0.9 | EVD-044：Mac Chrome 斷網啟動 | UNVERIFIED |
| PG-REQ-080 | W01 | CR-001 | EVD-050：Safari 內完成五輪戰鬥 | PASS（只限 iPhone Safari；PWA 未測） |
| PG-REQ-081 | W02 | CR-001 | 兩站逐檔雜湊一致；EVD-044 | UNVERIFIED |
| PG-REQ-082 | W01 | CR-001 | EVD-044 | UNVERIFIED |
| PG-REQ-083 | W04 | CR-001 | — | NOT TESTED |
| PG-REQ-084 | W05 | CR-001 | EVD-044 | UNVERIFIED |
| PG-REQ-085 | W06 | CR-001 | EVD-045 | UNVERIFIED |
| PG-REQ-086 | W07 | CR-001 | EVD-044、EVD-033 | UNVERIFIED |
| PG-REQ-087 | W03 | CR-001 | EVD-045，模擬觸控 | UNVERIFIED |
| PG-REQ-088 | W08 | CR-001 | EVD-044、EVD-045 | UNVERIFIED |
| PG-REQ-089 | W09 | CR-001 | EVD-046，本機資料庫 | UNVERIFIED；雲端押後（DEC-015） |
| PG-REQ-090 | W10 | CR-001 | EVD-046，本機資料庫 | UNVERIFIED；雲端押後（DEC-015） |
| PG-REQ-091 | 程式檢查 | CR-001 | 程式搜尋：瀏覽器呼叫只在 `game/platform/platform.gd` | PASS |
| PG-REQ-092 | W11 | CR-001 | CI 51813053097；版本 `3dc3696b` | PASS |

M0 的 22 項規則測試只檢查試作，不當作正式遊戲需求的驗收；所以遊戲規則各項仍是 NOT TESTED。證據位置見 [M0-WEB 報告](../reports/M0-WEB-REPORT.md)。

未獲批准的提案見 SDD v1.1 第 3 節（`PG-ASM`）。
