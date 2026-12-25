# CR-001 — Platform Correction & Full-Stack Architecture

日期：2026-12-25｜狀態：**APPROVED**（Owner 指令「Web-First Platform & Full-Stack Architecture」）

**WEB FIRST, NOT WEB ONLY.** 標準組合：GitHub + GitHub Pages + Supabase + Vercel。適用於本專案及後續遊戲專案。

## 改變

| 項目 | v1.0 | v1.1 |
|---|---|---|
| 主要平台 | 原生 iOS | Web App／PWA |
| 主要驗收環境 | iPhone 原生 App | iPhone Safari、Standalone PWA |
| Xcode、IPA、開發者帳戶 | 現階段需要 | 延後至 `NATIVE_IOS_ADAPTATION_PHASE` |
| 渲染 | Godot Mobile（Metal） | Godot Compatibility（WebGL 2.0），單線程優先 |
| 網絡 | 不下載、不上傳 | 首次下載後離線；雲端同步可選 |
| 後端 | 無 | Supabase，只存可選副本 |

## 不變
玩法、A 及 B 雙模式、DEC-001 至 010、160 人及 60 fps 目標、P02 負載、美術及動畫標準、零付費、Godot 及 Blender。Phase 0 及 Phase 1 不重做，全部歷史規格及證據保留。

## Native 結果的地位
Mac 原生測試保存為 `M0_NATIVE_PERFORMANCE_BASELINE`，只作技術參考，不得代替 Web 或 iPhone 驗收。

## 受影響文件
SDD v1.1、CHANGELOG、REQUIREMENTS、[Web 架構](../architecture/WEB-ARCHITECTURE.md)、[資料庫及安全](../architecture/BACKEND-AND-SECURITY.md)、[部署](../plans/DEPLOYMENT.md)、[Web 測試方案](../plans/WEB-TEST-PLAN.md)、[M1 計劃](../plans/M1-EXECUTION-PLAN.md)、AGENTS、CLAUDE、README、state。

## 階段
`M0_WEB_ADAPTATION` → `M0_WEB_TECHNICAL_REVIEW` / `PENDING_OWNER_ACCEPTANCE`。未經批准不得進入 M1。
