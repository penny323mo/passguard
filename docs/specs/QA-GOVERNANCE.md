# QA 及自主執行規則

依據：Owner 指令 M0-R1（2026-12-26，DEC-016）。長期有效。SDD v1.1 基線不變。

## 角色
| Owner | 開發代理 |
|---|---|
| 產品方向、玩法、美術方向、正常遊玩、最終驗收 | 全部工程測試、診斷、修正、部署及證據 |

不可要求 Owner 執行功能測試、Benchmark 或診斷，亦不可要求抄錄數據、收集日誌或逐項填表。需要帳戶、費用或授權時，集中提交一次方案。

## 執行循環
Reproduce → Diagnose → Optimize → Test → Compare → Commit → Deploy → Verify

- 先有對照實驗，才實施優化。每次優化附改前、改後數據及同鏡畫面。
- 不得以減兵、取消重要動畫或大幅降低畫質取得 PASS。
- 一般工程問題自行處理。約每 30 分鐘有新進展才匯報。

## 環境標記
每項結果必須寫明環境，不可互相代替。

| 代號 | 環境 | 可證明 |
|---|---|---|
| SIM | 桌面瀏覽器模擬手機尺寸及觸控 | 功能、版面 |
| CR | Chromium | 功能、相對效能 |
| WK | Desktop WebKit（Playwright） | WebKit 兼容 |
| SF | macOS Safari | Safari 兼容 |
| IOS-SIM | iOS 模擬器的 Safari | iOS 介面及兼容；**不可證明效能** |
| IP | 真實 iPhone Safari | 驗收 |
| PWA | 真實 iPhone Standalone PWA | 驗收 |

沒有真機途徑時，IP 及 PWA 標為 BLOCKED 或 UNVERIFIED。

## 資料
診斷報告只留在裝置內，由使用者自行分享。未經授權不上傳。
