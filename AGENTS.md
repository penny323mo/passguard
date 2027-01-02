# AGENTS.md — PassGuard 所有 Agent 的共同規則

本專案嚴格遵循 Spec-driven Development（SDD）。目前階段及狀態見 [state/current.md](state/current.md)。

**平台策略（CR-001）：WEB FIRST, NOT WEB ONLY.** GitHub + GitHub Pages + Supabase + Vercel。主要驗收環境是 iPhone Safari 及 Standalone PWA。Local-first，可離線。原生 iOS 延後；欠 Xcode 不是現階段的阻塞原因。規格：[SDD v1.1](docs/specs/PassGuard-SDD-v1.1.md)。

## 開工
1. 核對 `/Volumes/Ext` 已掛載，而且 Volume UUID 是 `360D7A4A-C608-4682-83A6-F846453A166D`。不符即停止寫入，不可自建假目錄。
2. 讀 `state/current.md`，確認目前 Phase 及已獲 Owner 批准的範圍。
3. 核對 session 是否以 Dangerous Skip Permissions 或 Remote Control 運行；如是，向 Owner 報告。

## SDD 流程
- 次序：Requirements → Specification → Architecture → Implementation Plan → Owner Approval → Development → Verification → Acceptance → Release。
- 詳細規則見 [docs/specs/SDD-PROCESS.md](docs/specs/SDD-PROCESS.md)。
- 所有需求必須在 [docs/specs/REQUIREMENTS.md](docs/specs/REQUIREMENTS.md) 有唯一 ID、驗收標準、測試方法及證據追蹤。
- 未經 Owner 批准，不得將假設視為正式規格。
- 沒有已批准的 spec，不得寫遊戲程式。
- 未經 Owner 明確批准，不得進入下一個 Phase。
- 規格有缺漏或矛盾時，記錄並詢問 Owner，不得自行補作。

## Owner 不是 QA
Owner 只負責產品方向、玩法、美術方向、正常遊玩及最終驗收。測試、診斷及證據由 Agent 負責，不可要求 Owner 逐個版本測試、收集日誌或填表。詳見 [docs/specs/QA-GOVERNANCE.md](docs/specs/QA-GOVERNANCE.md)。

## 永遠不可
- 虛構遊戲規格、參考影片內容、測試結果、證據或已完成的工作。
- 使用本機 Codex 配額（包括 Codex CLI、Codex plugin 及其 subagent）。
- 自行啟用 Dangerous Skip Permissions 或 Remote Control。
- 修改、搬移或影響 `/Volumes/Ext/GameProjects/StreetKings/` 或其他專案；只可唯讀參考。
- 停止其他專案正在執行的程序。
- 提交秘密、憑證或簽署資料；把 Supabase service role 或 secret key 放入前端。
- 上載第三方參考影片、大型原始素材或私人證據至 GitHub 或部署平台。
- 使用或修改其他專案的 Supabase、Vercel、GitHub 資源；更改任何 repo 的公開狀態；升級付費方案。
- 以 Mac 結果代替 iPhone 驗收。

## 自動化測試必須靜音（Owner 指示，2026-12-27）
Owner 在家會聽到這部 Mac 的喇叭。所有 session 及 subagent 的測試、截圖、錄影及量度都不可發聲：
- Godot 只經 `tools/godot.sh` 啟動（已加 `--audio-driver Dummy`），包括臨時腳本。
- Chrome／puppeteer 只經 `tests/web/quiet_browser.mjs` 啟動（已加 `--mute-audio`）。
- Playwright 的 `test` 只由 `tests/e2e/quiet.mjs` 匯入（WebKit 沒有靜音參數，頁面載入前令音訊引擎保持暫停）。
- 新增啟動方式時，須用 `/usr/bin/log show` 查 `com.apple.coreaudio` 的 `setPlayState Started`，確認沒有紀錄。
- 只可改測試路徑；玩家版照常有聲。不可更改系統音量或停止其他程式。

## Blender 一次只可以跑一個（Owner 指示，2027-01-02）
2026-12-28 `try.sh` 同時開了 5 個 Blender，用約 19.6 GB，部機只有 16 GB，令 Mac 死機。所有 session、subagent 及臨時腳本都要遵守：
- 全機同一時間只可以有一個 Blender。只經 `tools/blender.sh` 啟動，不可直接執行 `Blender.app` 內的程式，也不可另寫繞過它的啟動方式。
- `tools/blender.sh` 會排隊等鎖（`../tools/blender.lock`）、等其他已開的 Blender 結束，並以 `memory_pressure -Q` 檢查：空閒記憶體少於 40% 就等。不可為了快而調低 `BLENDER_FREE` 或刪除鎖檔。
- 多個兵種、場景或圖片要逐個製作，不可用 `&` 並行。要限時用 `BLENDER_LIMIT=<秒>`，排隊時間不計。
- 新增或大改 Blender 腳本時，先用一個項目試跑，期間每 2 秒以 `footprint -p <pid>` 及 `top -l 1 -pid <pid> -stats mem` 記錄最高記憶體用量，正常才做其餘。不可只看 `/usr/bin/time -l` 或 `ps`：它們不計顯示記憶體，會報細。參考值（2027-01-02，弓兵）：最高約 5.4 GB，空閒最低 33%。以顯示卡出圖（Cycles GPU）更多：建築預覽圖曾達 9.3 GB，此類工作須加 `BLENDER_FREE=65`。

## 開發節奏（Owner 指示，2026-12-28）
- 直接開發、在本機驗證、commit 及 push。不可為每個細改動開 CI 或試玩。細改動只跑一次快速自動測試（`tests/check_scripts.sh`、`tests/battle.sh`）；全關卡試玩及瀏覽器測試只在出正式版前跑一次。
- 「記得不要重度測」（2026-12-28）：出正式版前只做快速自動測試及一次瀏覽器輕量試玩；不跑全關卡瀏覽器試玩，除非 Owner 要求。此項取代上文「出正式版前跑一次」全關卡試玩。
- 「不要用大量精力純測試」（2026-12-28）：不做大量模擬對戰來調校或證明設計，精力放在遊戲本身。
- push 到 `main` 不會觸發 CI；只有 `v*` 正式版會自動建置及部署。細改動儲成一批才出版本。
- 打 `v*` 標籤前，須以 Safari 引擎驗證本機建置可完整安裝：`node tests/e2e/install.mjs <本機網址> <版本>`；改動 `web/static/` 時另跑 `tests/web/rescue.test.mjs`。只用 Chrome 測試曾漏掉令 iPhone 無法更新的問題（v1.8.27）。
- `heavy.yml` 及 `ios-sim.yml` 只在本機做不到時才人手啟動；全關卡測試及繪圖開支優先在本機跑（避開共用 Mac 的限制時段）。

## 須先獲 Owner 批准
- 安裝新依賴或工具。
- GitHub 或 Supabase 付費、任何破壞性 migration。
- 進入 M2 或更後階段（M1 已批准，DEC-017）。

## 已獲批准（DEC-012，只限 PassGuard 及免費配額）
GitHub repo 及 push、CI、GitHub Pages、Vercel Preview。Supabase 雲端部署暫緩（DEC-015）；現有 schema、migration、RLS、同步接口及本地存檔必須保留。

DEC-013：Owner 已把 repo 改為 **Public**，並要求 GitHub Pages 及 Vercel 雙平台公開連結。因此任何提交都會公開：不可包含參考影片、對照片、個人資料或憑證。兩個平台只發佈同一個 `v*` release 的檔案。

DEC-024（2026-12-29）：Owner 指示暫時只發佈到 GitHub Pages。不部署、不檢查 Vercel；`tools/promote_release.sh <tag>` 預設只驗證 GitHub Pages。

DEC-026（2026-12-29）：V1.0 只需 GitHub Pages 一個網址，不需要全關卡重跑。

## 平台分離
`game/sim/` 及存檔格式不可呼叫瀏覽器。平台功能只經 `game/platform/platform.gd`。

## 儲存位置
以下目錄與 `repo/` 同級，在外置 SSD，不進 Git：

| 目錄 | 用途 |
|---|---|
| `../source-assets/` | 原始素材：`references/`（Owner 提供的參考影片）、`blender/`、`characters/`、`animations/`、`textures/`、`environments/`、`audio/` |
| `../builds/` | 編譯產物 |
| `../exports/` | 匯出成品 |
| `../evidence/` | 測試證據（截圖、錄影、紀錄） |
| `../benchmarks/` | 效能量度資料 |
| `../archive/` | 封存 |

## 慣例
- 文件用繁體中文，技術名詞保留英文；程式識別字用英文。
