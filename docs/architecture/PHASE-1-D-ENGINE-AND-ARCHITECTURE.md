# D. 技術架構及引擎選型報告

> **M0 更新（2026-12-25）：** 引擎建議維持 Godot 4.7.2。R1 與 R3 在 Mac 上分不出勝負，待真機定案，見 [M0 引擎選型](../reports/M0-ENGINE-DECISION.md)。探索上限為 200 名（DEC-003），本文的 220 作廢。

日期：2026-12-25｜狀態：PROPOSED，待 Owner 批准｜**沒有任何實測**；本報告的效能數字都是目標或計算。

## 1. 建議
1. 引擎：**Godot 4.7.2**，Mobile 渲染器，原生 iOS。
2. 兵團：**混合渲染**。將領、巨人、騎兵及我方近處單位用完整骨架；大量步兵用 GPU 骨架動畫批次繪製。
3. 模擬與畫面完全分離，60 Hz 固定步，typed GDScript 起步，熱點保留 C++ 後路。
4. **M0 設硬性關卡**：真機負載比較不達標，便以同一測試評估 Unity，不以降低畫質解決。

## 2. 引擎比較

| | Godot 4.7.2 | Unity 6 | Unreal 5 |
|---|---|---|---|
| iOS 原生 | 支援；須 macOS 及 Xcode [1] | 成熟 | 支援 |
| 大量角色 | MultiMesh 可一次繪製大量實例，但沒有逐實例剔除 [2]；骨架批次須自製 shader | 可用自製或第三方 GPU 動畫。官方 Entities Graphics 1.3 相容表把 iOS 列為不支援 [3] | 功能最強，專案亦最重 |
| 動畫工具 | 足夠，較簡單 | 較成熟 | 最成熟 |
| Agent 維護 | 場景及設定為文字檔，容易檢查及自動測試 | 可行，較多編輯器步驟 | 大量二進位資產，較難 |
| 本機經驗 | StreetKings 已使用 4.7.2 | 沒有 | 沒有 |
| 授權 | MIT | Personal 上限為過去 12 個月收入或集資 20 萬美元 [4] | 商業條款須另行核對 [5] |
| 結論 | **首選** | 後備 | 不建議 |

選 Godot 不是因為它的兵團效能最好，而是模擬可無畫面測試、重播容易、流程可全自動。**它最弱的一點正是本專案最大風險**，所以 M0 必須先測。

Godot 4.8 已發布。M0 只鎖定一個版本；沒有必要功能時不追新版。

## 3. StreetKings 的經驗（唯讀參考）

| 經驗 | 對 PassGuard 的意義 |
|---|---|
| iOS 工程曾輸出，但從未編譯，因為沒有 Xcode（KI-03） | iOS 流程完全未驗證，要最先處理 |
| 未有正式 iPhone 效能測試（KI-02） | 不能引用其幀率作保證 |
| Owner 回報 A20 iPhone 最高畫質只有 40 FPS；推測為像素量過高（KI-29） | 內部解像度及抗鋸齒要列入 M0 測試 |
| 所有平台用 Compatibility 渲染器（ADR-012），因為要兼容網頁 | PassGuard 以原生為先，沒有此限制，不應照抄 |
| 程式建造角色，Owner 多次不滿外觀 | 角色應用專業素材 |
| 模擬與畫面分離、以重算作重播（ADR-011、014） | 沿用 |

## 4. 兵團渲染

普通兵在參考片只佔畫面高約 4%。在直屏約 2,500 px 高的 iPhone 上約 100 px，輪廓、動作時機及光影比多邊形數量更重要；但不得因此變成靜態模型。

| 方案 | 做法 | 優點 | 風險 |
|---|---|---|---|
| R1 全骨架 | 每兵獨立 `Skeleton3D` 及 `AnimationTree` | 混合自然、製作直接 | 160 名的 CPU 及繪製成本可能過高 |
| R2 頂點動畫貼圖 | 每格儲存所有頂點位置 | shader 最簡單 | 記憶體大：2,000 頂點 × 300 格 × 16 bytes ≈ 9.6 MB／兵種 |
| R3 骨架矩陣貼圖 | 每格只存骨架矩陣，shader 計算蒙皮 | 細：30 骨 × 300 格 × 48 bytes ≈ 0.43 MB／兵種；可混合兩段動作 | shader 較複雜，須自製 |

**建議：R3 加 R1 混合。** 每名士兵有獨立動作相位、朝向、命中染色及死亡動作。M0 同場比較 R1 及 R3，用相同模型、數量及鏡頭。R3 最少要支援兩段動作混合，否則轉換會跳格。

按兵種、LOD 及區域分批，因為 MultiMesh 只可整批剔除 [2]。陰影以 M0 比較簡化投影與真實陰影，不可預先取消。

## 5. 架構

```
關卡資料（文字） ─→ 模擬核心（60 Hz，無畫面） ─→ 狀態快照 + 事件 ─→ 畫面：骨架、兵團、特效、音效
輸入手勢 ─→ 指令（步數、序號） ─↑                     └→ 重播、測試、存檔
```

| 模組 | 責任 | 規則 |
|---|---|---|
| `sim` | 單位、隊形、索敵、傷害、掉落、勝負 | 不引用任何畫面節點；只用自己的亂數種子 |
| `command` | 手勢轉指令 | 無效指令必須返回原因 |
| `view` | 插值、動畫、特效、音效 | 只讀；不可改變生命或勝負 |
| `data` | 關卡、兵種、動作時間表 | 載入時驗證 |
| `save` | 快照、重播、進度 | 寫暫存檔，驗證後替換 |

- 單位資料用連續陣列，空間分區尋敵，避免每兵一個 Node 承擔邏輯。
- 目標：220 名單位，模擬 P95 ≤ 4 ms（真機）。未達標而且演算法已優化，才提出 C++ 擴充；需要新依賴，須 Owner 批准。
- 重播只保證同一版本、同一裝置類型一致；跨 CPU 一致性屬未證實，須測試。
- 掉落在擊殺當步產生事件，屬模擬的一部分，不由畫面決定。

## 6. 素材製作

流程：來源素材 → Blender 統一比例、骨架、原點 → GLB → 自動檢查 → 動作貼圖烘焙 → 同鏡頭對照圖。

| 路線 | 評估 |
|---|---|
| S1 購買可商用素材再改造 | **建議。** 最快達到基本質素；須原創紋章、配色及配件，避免像現成素材 |
| S2 委託美術及動畫師 | 質素及一致性最好；成本由報價決定 |
| S3 Agent 以程式及公開動捕製作 | 不建議作主角。StreetKings 已顯示觀感風險；可用於場景小物、特效及工具 |

建議組合為 S1 加少量 S2：戰馬、將領及騎兵衝鋒最難，優先委託。我沒有查詢報價，不提供金額。每項素材必須登記來源、商用及修改權。

## 7. 環境缺口

| 項目 | 現況 | 需要 |
|---|---|---|
| Xcode | 只有 Command Line Tools | M0 前由 Owner 安裝及登入 |
| Apple 帳戶及簽署 | 未核實 | Owner 提供 |
| 測試 iPhone | 未指定型號 | Owner 提供 |
| Godot、Blender | PassGuard 沒有；StreetKings 有自用版本 | 批准獨立安裝。不建議共用，因為 StreetKings 的 Godot 有自己的排隊及設定 |

## 8. 來源
經搜尋摘要取得，未逐頁核對全文；落實前要重新確認。
1. [Godot 4.7：Exporting for iOS](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_ios.html)
2. [Godot：Using MultiMesh](https://docs.godotengine.org/en/4.8/tutorials/performance/using_multimesh.html)、[Optimizing 3D performance](https://docs.godotengine.org/en/4.7/tutorials/performance/optimizing_3d_performance.html)
3. [Entities Graphics 1.3 相容性](https://docs.unity3d.com/Packages/com.unity.entities.graphics@1.3/manual/requirements-and-compatibility.html)
4. [Unity Plans](https://unity.com/products)
5. [Unreal EULA](https://www.unrealengine.com/eula/unreal)

另有[開發者紀錄](https://forum.godotengine.org/t/2-5d-europe-working-title-medieval-england-rts-from-2-5d-sprites-to-full-3d-in-godot-4-c/145737)以 Godot 4.7、MultiMesh 及動畫貼圖在高階 PC 繪製 5,000 名士兵。這只說明方法可行，**不能證明 iPhone 效能**。
