# Phase 0 初始化報告

- 日期：2026-12-25（第 2 版，按 Owner 更新後的 Phase 0 指令）
- 狀態：`PHASE_0_INITIALIZED`／`PENDING_OWNER_APPROVAL`

## 1. 外置 SSD 及路徑

| 項目 | 值 |
|---|---|
| Project Root | `/Volumes/Ext/GameProjects/PassGuard/` |
| Repository Root | `/Volumes/Ext/GameProjects/PassGuard/repo/` |
| SSD | `/Volumes/Ext`，APFS，USB，可讀寫，可用約 716 GiB |
| Volume UUID | `360D7A4A-C608-4682-83A6-F846453A166D` |

## 2. Git Repository

獨立 repo，分支 `main`，沒有遠端。未有 commit，所有檔案為 untracked，等待 Owner 指示。

## 3. 實際目錄結構

```
PassGuard/
├── repo/
│   ├── docs/{specs,plans,architecture,reports}/
│   ├── state/
│   ├── game/
│   ├── tests/
│   ├── tools/
│   ├── web/
│   └── .github/
├── source-assets/{references,blender,characters,animations,textures,environments,audio}/
├── builds/
├── exports/
├── evidence/
├── benchmarks/
└── archive/
```

## 4. 工程治理文件

| 文件 | 用途 |
|---|---|
| `CLAUDE.md` | 指向 `AGENTS.md` |
| `AGENTS.md` | 共同規則、限制、儲存位置 |
| `README.md` | 專案入口 |
| `.gitignore` | 排除大型檔案、秘密及暫存；引擎規則待定 |
| `state/current.md` | 目前狀態 |
| `docs/specs/SDD-PROCESS.md` | SDD 流程、ID、狀態及批准規則 |
| `docs/specs/REQUIREMENTS.md` | 需求、假設及證據登記（目前為空） |

## 5. 現有開發工具及版本

| 工具 | 版本 |
|---|---|
| macOS | 27.2.1，arm64 |
| Git | 2.54.0 |
| GitHub CLI | 2.92.0 |
| Node.js／npm | 26.7.0／11.19.0 |
| Bun | 1.3.13 |
| Python／uv | 3.9.6／0.11.7 |
| Apple clang／Swift | 21.0.0／6.3.1 |
| ffmpeg、ffprobe | 8.1 |
| jq | 1.7.1 |
| Homebrew | 7.0.9 |
| Claude Code | 2.1.358 |
| Codex CLI | 已安裝，未使用，未查版本 |

## 6. 開發環境

- **可用：** Git、Node／Bun、Python、命令列 C／Swift 編譯器、影片分析工具。
- **PassGuard 沒有：** 遊戲引擎、Blender。StreetKings 專案內有自用的 Godot 4.7.2 及 Blender 5.2.6；PassGuard 沒有使用，日後是否共用由 Owner 決定。
- **系統找不到：** 完整 Xcode（只有 Command Line Tools）、Git LFS、CMake、pnpm、Vercel CLI、ImageMagick。
- 是否需要以上工具，要待規格決定。沒有安裝任何工具。

## 7. 參考素材及規格

| 項目 | 狀態 |
|---|---|
| 原始參考影片 | 已收到（2026-12-25），見 [觀察紀錄](../specs/REFERENCE-VIDEO-OBSERVATIONS.md) |
| 正式遊戲規格 | 缺少 |
| 遊戲引擎及目標平台 | 未決定 |
| 美術、動畫、音效素材及授權資料 | 缺少 |

## 8. 驗收矩陣

| # | 項目 | 結果 | 說明 |
|---|---|---|---|
| 1 | SSD 掛載及工作目錄 | PASS | UUID、可寫狀態及路徑已核對 |
| 2 | 獨立 Git Repository | PASS | 已初始化；未有 commit |
| 3 | 指定目錄結構 | PASS | 逐一核對存在 |
| 4 | 五份核心治理文件 | PASS | 全部存在而且有內容 |
| 5 | SDD 機制及需求追蹤 | PASS | 流程及登記表已建立；未有需求可實際試行 |
| 6 | 檔案儲存於 Ext SSD | PASS | 整個專案在 SSD |
| 7 | 不影響其他專案及程序 | PASS | 對 StreetKings 只執行唯讀指令；沒有停止任何程序 |
| 8 | 不使用 Codex 配額 | PASS | 沒有呼叫 Codex |
| 9 | 不自行啟用 Dangerous Skip Permissions 或 Remote Control | PASS | Agent 沒有啟用。但 session 由使用者以 `--dangerously-skip-permissions` 啟動，並執行過 `/remote-control`，見下文 |
| 10 | 不安裝工具或依賴 | PASS | 沒有安裝 |
| 11 | 不建立遠端、不部署 | PASS | 沒有遠端，沒有部署 |
| 12 | 不虛構內容、不開始遊戲開發 | PASS | 需求登記為空，沒有遊戲程式 |
| 13 | 原始參考影片 | PASS | 已存入 SSD，SHA-256 與上載檔案一致 |
| 14 | 正式遊戲規格 | BLOCKED | Owner 未提供 |
| 15 | 進入 Phase 1 | BLOCKED | 等待第 14 項及 Owner 批准 |

第 9 項說明：第 1 版指令寫「禁止」，因此當時列為 FAIL；現行指令改為「不得自行啟用」，因此按新標準為 PASS。本 session 仍然略過權限確認。如 Owner 不想這樣，應以普通 `claude` 重開。
