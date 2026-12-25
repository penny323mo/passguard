# PassGuard

直屏 3D 小隊守城遊戲，採用嚴格 Spec-driven Development（SDD）。**Web First**：iPhone Safari 及 PWA 優先，可離線遊玩，原生 iOS 延後。

**試玩（毋須登入，請直握手機）：**

| 平台 | 網址 |
|---|---|
| GitHub Pages | <https://penny323mo.github.io/passguard/> |
| Vercel | <https://passguard-dun-xi.vercel.app/> |

兩邊由同一個 release 檔案提供，內容相同。存檔由瀏覽器按網址分開保存，請固定使用其中一個。

**v1.0.0。內容：** 元素弓手及兵團合陣兩個模式，各六關，林道及石堡兩個場景。iPhone 效能驗收未完成，見 [state/current.md](state/current.md)。

| 文件 | 內容 |
|---|---|
| [state/current.md](state/current.md) | 目前狀態及等待事項 |
| [AGENTS.md](AGENTS.md) | 所有 Agent 的共同規則 |
| [docs/specs/SDD-PROCESS.md](docs/specs/SDD-PROCESS.md) | SDD 流程、ID 及批准規則 |
| [docs/specs/REQUIREMENTS.md](docs/specs/REQUIREMENTS.md) | 需求登記及證據追蹤 |
| [docs/specs/REFERENCE-VIDEO-OBSERVATIONS.md](docs/specs/REFERENCE-VIDEO-OBSERVATIONS.md) | 參考影片觀察（非正式規格） |
| [docs/specs/PassGuard-SDD-v1.1.md](docs/specs/PassGuard-SDD-v1.1.md) | **正式規格 SDD v1.1** |
| [docs/specs/CR-001-WEB-FIRST.md](docs/specs/CR-001-WEB-FIRST.md) | 平台更正 |
| [docs/architecture/WEB-ARCHITECTURE.md](docs/architecture/WEB-ARCHITECTURE.md) | Web 及全端架構 |
| [docs/plans/DEPLOYMENT.md](docs/plans/DEPLOYMENT.md) | 部署 |
| [docs/reports/PHASE-0-INITIALIZATION.md](docs/reports/PHASE-0-INITIALIZATION.md) | Phase 0 報告 |

## 目錄

- `docs/`：規格（`specs/`）、架構（`architecture/`）、計劃（`plans/`）、報告（`reports/`）
- `state/`：專案狀態
- `game/`：Godot 專案；`web/`：網頁外殼；`supabase/`：資料庫；`tests/`、`tools/`：測試及工具

## 常用指令
`tools/test.sh`、`tests/battle.sh`、`node tests/web/play.test.mjs <網址>`、`node tests/web/stages.test.mjs <網址>`、`cd tests/backend && npm test`、`tools/web_build.sh <目錄>`、`node tools/web_verify.mjs <網址>`
- 大型素材、產物及證據在 repo 外的同級目錄，見 [AGENTS.md](AGENTS.md#儲存位置)
