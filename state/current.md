# Current State

```
M1_PRODUCTION
```

| 項目 | 值 |
|---|---|
| 更新 | 2026-12-26 |
| Phase 0 | Owner：ACCEPT WITH CONDITIONS；基線 commit `95bde3f` |
| Phase 1 | Owner：ACCEPT WITH CONDITIONS；基線現為 [SDD v1.1](../docs/specs/PassGuard-SDD-v1.1.md)（[CR-001](../docs/specs/CR-001-WEB-FIRST.md)） |
| M0 | CONDITIONAL PROCEED，TECHNICAL DEBT RETAINED（DEC-017）。不代表測試全部通過 |
| M1 | v1.0.0 已發佈：兩個模式各六關、林道及石堡兩個場景；iPhone 驗收未完成 |
| 已批准需求 | 51 |
| 遊戲程式 | v1.0.0：A01–A06、B01–B06 由主畫面至結算可玩 |
| Git | `main`；Public（DEC-013）：https://github.com/penny323mo/passguard |
| GitHub Pages | https://penny323mo.github.io/passguard/ |
| Vercel | https://passguard-dun-xi.vercel.app/ |
| Supabase | 雲端暫緩（DEC-015）；本機設計及測試保留 |

## Phase 1 文件
- A [影片深度分析](../docs/reports/PHASE-1-A-VIDEO-ANALYSIS.md)
- B [SDD v0.9 審核](../docs/reports/PHASE-1-B-SDD-REVIEW.md)
- C [差異矩陣](../docs/reports/PHASE-1-C-DIFF-MATRIX.md)
- D [架構及引擎](../docs/architecture/PHASE-1-D-ENGINE-AND-ARCHITECTURE.md)
- E [美術動畫驗收](../docs/specs/PHASE-1-E-ART-ANIMATION-ACCEPTANCE.md)
- F [里程碑及測試](../docs/plans/PHASE-1-F-MILESTONES-AND-TESTS.md)
- G [SDD v1.0 候選稿](../docs/specs/PassGuard-SDD-v1.0-candidate.md)
- [原始素材登記](../docs/specs/REFERENCE-SOURCES.md)

## 工作線
| 線 | 目前工作 |
|---|---|
| A 玩法 | 選單、卡牌、掉卡、元素、合陣、波次、勝敗、結算、存檔 |
| B 美術 | 元素特效、將領及投石砲、動作、外貌變化 |
| C 效能及 QA | iPhone 約 18 秒後變慢（160 人 20.5 fps，FAIL）；自動化回歸 |

未驗收：iPhone 160 人效能、PWA、20 分鐘真機耐久。

## v1.0.0 正式版（EVD-067，`../evidence/m1/v1.0.0/`）
- 內容：元素弓手、兵團合陣兩個模式各六關；主選單、選關、卡牌、戰鬥、結算、存檔及續戰、戰鬥紀錄、設定、音樂音效；離線可玩。程式內容與 rc.5 相同。
- iOS 模擬器對照完成：曾在真 iPhone 運行的 M0 版 `3dc3696b` 與 rc.4 在同一虛擬機同樣斷圖，所以該環境**不能判斷遊戲好壞**。這不證明 iPhone 沒有問題。
- **未驗收**：iPhone Safari 效能（最後真機紀錄 160 人 20.5 fps，FAIL）、iPhone PWA、20 分鐘真機耐久、Owner 美術評分。沒有可由 Agent 操作的真機，BLOCKED。

## v1.0.0-rc.5（EVD-066）
- 修正只在網頁版出現的畫面缺陷：砲擊及煙塵變成邊緣生硬的白色色塊；遠霧過濃令敵兵褪色。以往截圖用原生繪圖器，所以沒有發現。
- **以後畫面檢查必須加 `--rendering-method gl_compatibility`，與網頁版一致。**

## v1.0.0-rc.4 及 rc.3（EVD-065，`../evidence/m1/v1.0.0/`）
- 命中染色不再令士兵全身變白；「減少閃光」現時包括士兵及亮光特效（FX-03）。
- 相鄰士兵同時倒地不再用同一動作（修正前約三分一相同）；ANM-01 至 09 全部有自動檢查。
- 將領預警加深淺雙線，灰階下可辨；冰、火圈保留元素顏色。
- 本機網頁版十二關 12/12 由倒數至勝利。線上版本亦 12/12（兩個網址各六關），操作及斷網測試兩邊零失敗。
- iOS 模擬器對照結果見 v1.0.0。
- 試過剔走畫面外的場景物件：Godot 本身已處理，只減 0–6% 三角形，且闊屏畫面有細微差別，已還原。
- 逐條核對 SDD 後補上：戰鬥畫面顯示版本（PG-REQ-082）；二階四元素、射界內外、同步同時結算的測試；24 個打法各重複十次，結果全部一致。由 rc.4 發佈；線上十二關 12/12（兩個網址各六關），13 個檔案兩邊雜湊一致。
- GPU 開支（Mac，160 人，每畫面 3.55 ms）：去除 MSAA 為 2.85 ms，解析度 0.7 倍為 2.6 ms；兩者都降低畫質，不採用。Depth prepass 早已在網頁版關閉。

## v1.0.0-rc.2（EVD-064）
- 修正：巨漢的皮帶、腹甲及頸口穿模，加紅圍巾；所有膊甲頂部的黑點。
- 繪圖資源被系統回收時，頁面自動恢復並提供續戰；第一、二次會逐級降低繪圖解析度（桌面 Chrome 測試通過）。
- 影子及遠兵用簡化骨骼運算，畫面對照無可見差別；量度時有其他專案佔用 GPU。v1.0.0 重新量度六次交錯：3.53 對 3.55 ms，**在 Mac 沒有加快**；保留是因為畫面相同，iPhone 效果未知。
- iOS 模擬器（GitHub 虛擬機，iPhone 17）：rc.1 開場後出現「畫面資源被系統回收」，**FAIL，原因未明**；可能是虛擬機沒有真 GPU，亦可能影響真機。診斷流程：`ios-sim.yml`。

## v1.0.0-rc.1（EVD-063，`../evidence/m1/v1.0.0-rc.1/`）：V1.0 候選版
- 內容完整：兩個模式各六關、兩個場景、選單、卡牌、結算、存檔、紀錄重看、音樂及音效。
- 十二關在兩個線上網址各完成一次（v0.4.0-m1.3，自動玩家，24/24 由開始至結算獲勝，無頁面錯誤）。
- 新增自動測試：斷網冷啟動後兩個模式均可開戰；觸控反應 P95 50 ms（桌面 Chrome，不含螢幕延遲）。
- **未完成驗收**：iPhone Safari 及 PWA 的效能與操作。上次真機紀錄為 160 人變慢後 20.5 fps（FAIL），其後的減負未在 iPhone 重測。BLOCKED：沒有可由 Agent 操作的真機。

## v0.4.0-m1.3（EVD-062，`../evidence/m1/v0.4.0-m1.3/`）
- 戰場：敵陣間距加闊、敵潮加密（全關 54–290 名敵兵，高峰約 196 名活兵），士兵站位、朝向、布色有個別差異；行軍前傾、重擊拋飛、冰碎及燒焦死亡、二階弓手光環、命中時鏡頭震動（可關）。
- 功能：最近十局戰鬥紀錄可重看；切走頁面即暫停；中斷戰局與關卡表綁定。
- 效能：近景兵改用約 2,900 三角形的中距離模型，Mac 每畫面 3.87 → 3.52 ms（160 人）。壓縮骨骼資料試過會令模型變形，已還原。
- 自動測試：核心 22、對局及整個 App 75、網頁觸控 14；Playwright 的 Chromium 及 WebKit（桌面引擎模擬手機）全部通過，包括開合螢幕及 375 pt 屏每格最少 51.9 pt。
- iPhone、PWA：NOT TESTED。

## v0.3.0-m1.2（EVD-061，`../evidence/m1/v0.3.0-m1.2/`）
- 新增 A02–A06、B02–B06，合共十二關；第四至六關用新場景石堡。逐關解鎖，三星等於城門無損。出兵表由 `tools/stages.py` 產生，屬 PG-ASM，待 Owner 試玩後定案。
- 投石砲（Owner 指出）：舊版拋臂先向後揮、石頭由車頂憑空升起，而且遠近射程的重力各不相同。現在由斗中離手，水平速度不變，所有射程用同一重力。
- 自動測試（Mac）：核心規則 22、正式對局 68、動作片段 13（六種兵；敵將未納入檢查）、網頁觸控 14，全部通過。十二關不操作必敗，各有兩種打法獲勝（固定種子）。
- 舊版中斷的戰局會因關卡表改動而作廢；通關進度保留。
- GPU（Mac 相對值，160 人）：林道約 3.9 ms、石堡約 3.7 ms。iPhone：NOT TESTED。

## v0.2.0-m1.1（EVD-060，`../evidence/m1/v0.2.0-m1.1/`）
- 已做：主畫面、選模式、選關、戰前情報、倒數、戰鬥、暫停、結算、再戰、重看、進度、斷線後續戰；十種卡、擊殺掉卡及保底、四元素兩級、龍捲風、投石砲、騎兵、敵將、合陣、即時換位、音樂及音效。
- 自動測試（Mac）：核心規則 22、正式對局 33、網頁觸控 14、更新及存檔 10，全部通過。兩關各有兩種打法獲勝，不操作必敗。
- 未測：iPhone Safari、PWA。因此需求狀態不改為 PASS。
- 效能改動：網頁關閉重複深度繪製；7 格以外用輕量模型；連續掉幀時 3D 解像度自動降至最低 60%。Mac 每畫面 4.18 → 約 3.9 ms；iPhone 效果未知。
- 暫定值：A01、B01 新出兵表、開局手牌、掉卡位置由模擬調校，屬 PG-ASM，待 Owner 試玩後定案。
