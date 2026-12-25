# 部署方案

| 環境 | 來源 | 做法 |
|---|---|---|
| CI | 每次 push `main` 或 PR | 規則測試、資料庫測試、Web build、保存 artifact 14 日 |
| Vercel Preview | 重要版本 | `tools/web_build.sh` 後上載成品；每版有獨立網址 |
| Vercel Production | `v*` release（DEC-013） | 下載同一個 release 檔案，核對 SHA-256 後發佈：`tools/deploy_release.sh <tag>` |
| GitHub Pages | `v*` tag | CI 建立 release 後自動發佈同一檔案 |

Vercel 不連接 Git 自動部署，因為每次小改動都會產生部署，而且 Vercel 的環境沒有 Godot。

**版本：** `0.1.0-m0web.<commit>`，顯示於遊戲及 `version.json`。
**回滾：** Vercel 用 `vercel rollback` 或升回舊版；Pages 重新執行舊 tag。玩家端偵測到不同版本便提示更新，退回舊版亦一樣。較新格式的存檔不會被舊版覆寫。
**檢查：** `tools/web_verify.mjs <網址>`。
**憑證：** 只在本機鑰匙圈或 GitHub Secrets，不入 repo。
