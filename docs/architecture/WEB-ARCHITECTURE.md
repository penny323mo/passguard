# Web 及全端架構

依據 [CR-001](../specs/CR-001-WEB-FIRST.md)。狀態：M0-WEB 實作。

```
戰鬥核心 sim/ ── 畫面 view/ ── main.gd
                                 │ 只經 Platform
                    ┌────────────┴────────────┐
              Web：boot.js                 Native：user://
     安裝、更新、畫布、IndexedDB、生命週期
                    │ 可選
              cloud.mjs → Supabase
```

## 分層

| 層 | 檔案 | 責任 |
|---|---|---|
| 核心 | `game/sim/`、`game/data/` | 規則及數值，不知道平台 |
| 存檔格式 | `game/platform/save_data.gd` | 版本、SHA-256、升級、合併；各平台共用 |
| 平台介面 | `game/platform/platform.gd` | 唯一可呼叫瀏覽器的 GDScript |
| Web 外殼 | `web/static/boot.js`、`sw.js` | 見下 |
| 雲端 | `web/cloud.mjs`、`supabase/` | 可選；現時不隨遊戲發佈 |

## 決定

- **單線程。** 毋須 COOP／COEP header，GitHub Pages 可用；官方文件指 iOS 兼容較好。
- **Compatibility renderer。** Web 只有這個選擇。實例資料以 16-bit 浮點保存，因此動畫行號拆成整數及小數兩部分傳送。
- **完整安裝才切換版本。** 每個版本一個 Cache。每個檔案 SHA-256 正確後，才改變「使用中版本」指標。下載中斷時舊版仍可玩。
- **Service Worker 只讀。** 下載由頁面負責，可顯示真實進度，亦避免 iOS 中止長時間的 worker 安裝。
- **存檔。** IndexedDB 保存目前及上一份。目前一份雜湊不符時用上一份。
- **不同網址的資料不共用。** Vercel 與 Pages 是不同 origin，存檔及離線資料各自獨立。只有雲端同步可以共享。
- **同一 `github.io` 網域下的專案** 共用 origin，因此 Cache 名稱包含路徑。IndexedDB 名稱為 `passguard`。

## 未來原生 iOS
核心、素材及存檔格式直接沿用。需要新增的只有 `Platform` 的原生部分及渲染設定。現階段不投入。
