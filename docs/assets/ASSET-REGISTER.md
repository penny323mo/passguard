# 素材登記冊

日期：2026-12-25。總支出：**0**。沒有付款、訂閱或外判。

## 已用於 M0

| 素材 | 來源 | 授權 | 核實 | 用途 |
|---|---|---|---|---|
| Human Base Meshes v1.4.1（男性寫實體） | [Blender](https://download.blender.org/demo/asset-bundles/human-base-meshes/) | CC0 | 官方下載檔內每個素材的授權欄均為 `CC0`（作者 Dan Ulrich、Julien Kaspar 等），以 Blender 讀出；檔案大小與官方伺服器一致 | 五款人形的身體 |
| Rigged Horse（Lyndon Daniels） | [OpenGameArt](https://opengameart.org/content/rigged-horse) | CC0 1.0 | 素材頁標示 CC0，連結至 Creative Commons 條文 | 戰馬網格；動作由本專案重做 |
| 地面、石牆、布、皮、金屬貼圖；巨石、苔石、枯木 | [Poly Haven](https://polyhaven.com/license) | CC0，可商用 | 已讀授權頁 | 場景及角色烘焙 |
| 盔甲、衣物、武器、盾、旗 | 本專案 Blender 程序（`tools/pipeline/`） | 自製 | — | 全部兵種 |
| 全部動作 | 本專案（`tools/pipeline/clips.py`、`horse.py`） | 自製 | — | 走、待機、攻擊、受擊、格擋、提起、三款倒地、奔馳 |
| 樹、灌木、草、城牆 | 本專案（`env.py`） | 自製 | — | 場景 |

Poly Haven 使用項目：`park_dirt`、`brown_mud_leaves_01`、`leafy_grass`、`dirt_aerial_03`、`castle_brick_07`、`rock_wall_08`、`metal_plate`、`rusty_metal_02`、`brown_leather`、`cotton_jersey`、`poly_wool_herringbone`、`namaqualand_boulder_02`、`rock_moss_set_01`、`dead_tree_trunk`。

原始檔案的 SHA-256 見 [SOURCE-HASHES.txt](SOURCE-HASHES.txt)。生成步驟見 [PIPELINE.md](PIPELINE.md)。

## 引擎及介面
| 項目 | 授權 |
|---|---|
| Godot 4.7.2 | MIT；正式發行時須附授權聲明 |
| Noto Sans TC Bold（子集） | SIL OFL 1.1；授權文本隨遊戲附上 `game/assets/fonts/OFL.txt`；由 `tools/pipeline/font.sh` 產生 |
| 程式圖示 | 由本專案遊戲畫面擷取，佔位用 |

## 已下載但沒有使用
OpenGameArt Pony、Knight（mid poly）；Quaternius Knight；KayKit Adventurers、Skeletons。素材頁均標 CC0。Pony 及 KayKit 偏卡通，不合美術方向。OpenGameArt Knight 的 .blend 內含來歷不明的參考圖片，不應使用。

## 沒有使用
StreetKings 自製模型、CMU 動作資料（條款只有二手引述）、參考影片的任何圖像或角色。

## M1 新增
| 素材 | 來源 | 授權 |
|---|---|---|
| 音樂及全部音效（v1.4.0 起） | `tools/pipeline/orchestra.py` 用真實錄音編曲及混音；樂曲自行創作 | 樂器取樣：VSCO 2 Community Edition（github.com/sgossner/VSCO-2-CE，CC0 1.0） |
| 馬蹄、火、風、碎石、木裂錄音 | Wikimedia Commons：Six Horses Galloping By（CC0）、Fire Crackle（CC0）、Howling wind（CC0）、Assorted gravel rock and stones、Bones breaking wood fire ice crackling、Dry grass burning in open fireplace（後三項 Public domain） | 見左欄 |
| 全部六首配樂（`music_menu`、`music_field`、`music_war`、`music_battle`、`music_siege`、`music_boss`，v1.106.0 起） | `tools/pipeline/score.py`；樂曲自行創作；主奏樂器全部改用真錄音 | 古箏（Dan Tranh）、木笛、銅鑼、鈸、木魚：VCSL（CC0 1.0）；獨奏小提琴（奏成胡琴）、長笛、弦樂、銅管、大鼓：VSCO 2 CE（CC0 1.0） |
| 介面及標誌音效（`tap`、`page`、`pick`、`place`、`deny`、`card`、`coin`、`count`、`merge`、`enchant`、`mend`、`drum`、`horn`、`dread`、`start`、`win`、`lose`、`thunder`；`boom`、`breach`、`gate`、`slam` 加厚，v1.106.0 起） | `tools/pipeline/chimes.py` | VCSL 及 VSCO 2 CE（CC0 1.0）；紙聲、雷聲由程式合成 |
| 戰場分層聲（`bed_drums.wav`、`bed_hooves.wav`、`bed_flags.wav`） | `tools/pipeline/saga_music.py drums,hooves,flags`；旗聲由程式合成 | 鼓：VSCO 2 CE（CC0）；馬蹄：與原有 `hoof.wav` 相同的 Wikimedia Commons 錄音 |
| 行軍腳步聲（`march.wav`） | 由上列碎石錄音及 VSCO 2 CE 手鼓、剎車鼓合成（`orchestra.py march`） | 見左欄 |
| 雨聲及遠雷（`rain.wav`、`thunder.wav`） | 程式合成，沒有使用錄音（`orchestra.py rain`、`thunder`） | 自製 |
| 風聲及夜蟲（`air.wav`、`night.wav`） | 程式合成，沒有使用錄音（`orchestra.py air`） | 自製 |
| 重擊、橫掃、電、火、冰、奧術各兩個變化（`slam1.wav` 等 12 個） | 與原有音效相同的 VSCO 2 CE 及 Wikimedia Commons 錄音重新混合（`orchestra.py blows`） | 與原有音效相同 |
| 群眾錄音（v1.5.14 起的廝殺底聲、歡呼、首領低吼） | Wikimedia Commons：360703 eguobyte large-crowd-medium-distance-stereo（CC0）、211146 unfa another-crowd（CC0）、Festival concert people crowd（Public domain）；由 `orchestra.py crowd` 混音，低吼的喉音為合成 | 見左欄 |
| 主將頭像 `lead_cang.png` 及敵將頭像 `foe_fire/frost/thunder.png` | `tools/pipeline/castart.py`（Blender） | 以現有兵種模型繪成，授權同該等模型 |
| 鐵鏈及飛斧（`link.glb`、`axe.glb`）、顧滄招式圖示（`sk_*.png`） | `tools/pipeline/arms.py`、`armart.py`（Blender） | 自製；材質為 Poly Haven（CC0） |
| 糧船（`boat.glb`） | `tools/pipeline/boat.py`（Blender） | 自製；材質為 Poly Haven（CC0） |
| 採集點（`node_food.glb`、`node_wood.glb`、`node_gold.glb`） | `tools/pipeline/sources.py`（Blender） | 自製；材質為 Poly Haven（CC0） |
| 路上物資（`spoil_grain.glb`、`spoil_chest.glb`、`spoil_flag.glb`、`spoil_*.png`） | `tools/pipeline/spoils.py`（Blender） | 自製；材質為 Poly Haven（CC0） |
| 工事模型及圖（`stakes.glb`、`oil.png`、`pit.png`、`work_*.png`，v1.5.14 起） | `tools/pipeline/works.py`（Blender） | 自製；材質為 Poly Haven（CC0） |
| 號角圖示（`rally.png`，v1.5.31 起） | `tools/pipeline/rally.py`（Blender） | 自製；材質為 Poly Haven（CC0） |
| 進化圖示（`way_*.png`，v1.5.14 起） | `tools/pipeline/ways.py`（Blender） | 自製；材質為 Poly Haven（CC0） |
| 地形圖（`soil_*.png`，v1.5.14 起） | `tools/pipeline/soils.py`（Blender） | 自製；材質為 Poly Haven（CC0） |
| 舊音效（v1.3.19 或以前） | `tools/pipeline/audio.py` 自行合成 | 自製 |
| 遠征事件圖 `ev_*.jpg`（v1.5.10 起；鐵匠、伏兵、糧隊、烽火台自 v1.19.0） | `tools/pipeline/eventart.py`（Blender Cycles） | 自製；植物、石及材質為上述 Poly Haven（CC0），人物底模同上 |
| 特效圖 `fx_sheet.png` | `tools/pipeline/fluidart.py`（Blender 流體模擬：爆炸、煙塵）、`fxart.py`（火焰及靜態圖）、`fxpack.sh` 拼合 | 自製 |
| 戰場圖 `game/assets/field/*.webp`（v1.5.0 起） | `tools/pipeline/field.py`、`fieldpack.py`（Blender Cycles） | 自製；植物、石及材質為上述 Poly Haven（CC0）掃描素材 |
| 人物卡面的面部（v1.5.1 起） | `tools/pipeline/heads.py` | 頭形取自上述 human base meshes；皮膚、眼及毛髮自製 |
| 元素、戰鼓、落石、投石砲卡面（v1.5.0 起） | `tools/pipeline/elart.py`、`gemart.py`、`storeart.py`（糧草） | 自製；石為 Poly Haven（CC0） |
| 主畫面、戰役地圖、城池、卡面、主將像 | `tools/pipeline/keyart.py`、`mapart.py`、`castart.py`（Blender Cycles） | 自製；材質為上述 Poly Haven，人物底模同上 |
| 元素圖示、卡面、選單圖 | `tools/pipeline/icons.py`、`game/view/portraits.gd` 渲染 | 自製；人物底模同上 |
| 敵將、投石砲 | `tools/pipeline/units.py`、`env.py` | 自製；人物底模同上 |
| `title.ttf` | Noto Serif TC（google/fonts），SHA-256 `0077e18f…3d1b09c6`，取 wght 900 子集 | SIL OFL 1.1 |
- 石堡城牆、房屋、木桶、旗幟、火把（`fort.glb`）：自製，`tools/pipeline/env.py fort`；材質沿用上述 Poly Haven 石材及泥地。
| 自創戰營建築 `hall_*.glb`、圖示 `hall_*.png`（v1.81.0 起） | `tools/pipeline/halls.py`、`hallicons.py`（Blender） | 自製 |
| 自創戰營樹石圖 `copse.png`（v1.81.0 起） | `tools/pipeline/copse.py`（Blender Cycles） | 渲染自製；植物及石為 Poly Haven（CC0）：island_tree_02、tree_small_02、pine_sapling_small、searsia_lucida、shrub_04、boulder_01、namaqualand_boulder_02、rock_moss_set_01 |
| 自創戰營地面 `leafy_grass.jpg`、`park_dirt.jpg`、`forest_leaves_03.jpg`（v1.81.0 起） | Poly Haven，縮至 512 px | CC0 |
