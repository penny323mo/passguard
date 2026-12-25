# 資料庫架構及安全規格

依據 CR-001 第 3E、4 節。Migration：[`supabase/migrations/`](../../supabase/migrations/)。

**狀態：雲端部署暫緩（DEC-015）。** 沒有建立遠端 project，網頁版不包含同步程式。以下設計、migration、RLS 及 `web/cloud.mjs` 全部保留，恢復時直接使用。

**原則：** 沒有網絡、沒有登入或 Supabase 停用時，單機遊戲完全正常。

## 資料表

| 表 | 用途 | 玩家權限 |
|---|---|---|
| `game_saves` | 每人最多三格存檔；格式版本、修訂號、SHA-256 | 只限自己：讀、建立、更新、刪除 |
| `battle_records` | 戰鬥紀錄（種子、版本、結果） | 只限自己：讀、建立、刪除；不可修改 |
| `app_versions` | 版本及存檔格式兼容 | 所有人只讀；只有後端可寫 |

設定、關卡解鎖及進度都在存檔內容內，不另設表。統計由 `battle_records` 計算。

## 同步
1. 本地先寫，成功後才嘗試雲端。
2. 更新條件是「修訂號仍等於我上次見到的」。不符即有另一裝置先寫，重新讀取後合併。
3. 合併：解鎖取聯集，最佳成績取較高，設定取較後修改者。
4. 失敗按 1、2、4 秒重試；仍失敗則保留本地，等待下次。
5. 舊程式遇到較新格式：不寫入，提示更新。資料庫亦拒絕格式倒退。

## 安全
- 全部公開表啟用 RLS，先撤銷預設權限，再逐項授予。
- 身分只看 `auth.uid()`，不使用玩家可改的 metadata。
- 擁有人欄位不可更新；存檔上限 64 KB；雜湊由資料庫覆核。
- 前端只可使用 Publishable Key。Service role 或 secret key 不得進入前端、repo 或 CI 紀錄。
- 建議登入方式：先匿名登入，再由玩家自選連結帳戶。匿名帳戶清除瀏覽器後不能取回，介面須說明。**登入方式待 Owner 批准。**

## 測試
`cd tests/backend && npm test`：在本機 PostgreSQL（PGlite）執行真正的 migration 及同步程式。它不能代替正式 Supabase project 的測試及 Security Advisors。
