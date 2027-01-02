# 需求、測試及證據追蹤矩陣

規則見 [SDD-PROCESS.md](SDD-PROCESS.md)。需求內容及驗收標準以 [SDD v1.1](PassGuard-SDD-v1.1.md) 為準；測試定義見 [F 附件](../plans/PHASE-1-F-MILESTONES-AND-TESTS.md)及 [Web 測試方案](../plans/WEB-TEST-PLAN.md)。

結果只可為 PASS、FAIL、NOT TESTED、BLOCKED、UNVERIFIED。PASS 只用於驗收環境已實測的項目；只在 Mac 測過的寫 UNVERIFIED。

| 需求 | 測試 | 依據 | 證據 | 結果 |
|---|---|---|---|---|
| PG-REQ-001 | T08、真機 | v0.9 | — | NOT TESTED |
| PG-REQ-002 | 真機 | v0.9 | 模擬 375 pt 屏最細 51.9 pt（EVD-062）；真機未測 | NOT TESTED |
| PG-REQ-003 | 截圖 | DEC-009、v0.9 p18 | Mac／模擬環境：EVD-062 截圖 | UNVERIFIED |
| PG-REQ-004 | T09、V07 | DEC-001 | Mac／模擬環境：對局測試；網頁觸控 M1-kill-gives-card | UNVERIFIED |
| PG-REQ-005 | T10 | DEC-001 | Mac／模擬環境：對局測試 | UNVERIFIED |
| PG-REQ-006 | T01、T11 | v0.9 | Mac／模擬環境：對局測試 | UNVERIFIED |
| PG-REQ-007 | 資料驗證 | v0.9 | Mac／模擬環境：出兵表及卡表無有關欄位 | UNVERIFIED |
| PG-REQ-008 | P01、T02 | DEC-002 | Mac／模擬環境：觸控測試可提放；桌面 Chrome 觸控回應 P95 49–52 ms；真機未測 | NOT TESTED |
| PG-REQ-009 | T12 | DEC-002 | Mac／模擬環境：對局測試 | UNVERIFIED |
| PG-REQ-010 | T02、單元 | DEC-002 | Mac／模擬環境：對局測試 | UNVERIFIED |
| PG-REQ-011 | T05、T12 | DEC-002 | Mac／模擬環境：對局測試 | UNVERIFIED |
| PG-REQ-012 | T01、T02 | v0.9 | Mac／模擬環境：對局測試；M1-refused-card-returns | UNVERIFIED |
| PG-REQ-013 | T15 | DEC-006 | Mac／模擬環境：T15-second-language（EVD-062） | UNVERIFIED |
| PG-REQ-020 | T08 | v0.9 | Mac／模擬環境：T14-replay 十二關 | UNVERIFIED |
| PG-REQ-021 | T07、資料驗證 | DEC-007 | Mac／模擬環境：對局測試；同步同時結算 REQ-021-same-step | UNVERIFIED |
| PG-REQ-022 | T07 | v0.9 | Mac／模擬環境：對局測試；stages.test 十二關 | UNVERIFIED |
| PG-REQ-023 | 單元 | v0.9 p9 | Mac／模擬環境：核心規則測試；1.24 格內中、1.26 格外不中 | UNVERIFIED |
| PG-REQ-024 | T03 | v0.9 | Mac／模擬環境：T03 得 24、16、10 | UNVERIFIED |
| PG-REQ-025 | T05 | v0.9 | Mac／模擬環境：核心規則測試 | UNVERIFIED |
| PG-REQ-030 | 單元、T03 | v0.9 | Mac／模擬環境：對局測試；冰、雷、火二階各一測試 | UNVERIFIED |
| PG-REQ-031 | T13 | v0.9 p10 | Mac／模擬環境：對局測試；二階扇射測試 | UNVERIFIED |
| PG-REQ-034 | 單元 | v0.9 | Mac／模擬環境：對局測試 | UNVERIFIED |
| PG-REQ-040 | 單元 | v0.9 | Mac／模擬環境：核心及對局測試；投石拋物線四項 | UNVERIFIED |
| PG-REQ-041 | T04 | v0.9 | Mac／模擬環境：T04 | UNVERIFIED |
| PG-REQ-042 | T04 | DEC-002 | Mac／模擬環境：T04 | UNVERIFIED |
| PG-REQ-044 | T06、V04 | v0.9 p12 | Mac／模擬環境：核心規則測試 | UNVERIFIED |
| PG-REQ-050 | 單元 | v0.9 p15 | Mac／模擬環境：核心及對局測試 | UNVERIFIED |
| PG-REQ-053 | T14 | v0.9 | Mac／模擬環境：T14 十二關各兩種打法；24 個打法各十次，結果全部一致（EVD-065） | UNVERIFIED |
| PG-REQ-055 | T14 | DEC-004 | Mac／模擬環境：十二關網頁全程（EVD-062） | UNVERIFIED |
| PG-REQ-060 | V01–V07 | DEC-009、M0 指令 §6 | EVD-027 至 032、040、041；ANM-01 至 09 自動檢查全部通過（EVD-065） | UNVERIFIED（待 Owner 評分） |
| PG-REQ-061 | 素材登記 | v0.9 | [素材登記](../assets/ASSET-REGISTER.md) | UNVERIFIED |
| PG-REQ-062 | P02 | DEC-003 | EVD-050：iPhone Safari 160 人 P95 51 ms、變慢後 20.5 fps | **FAIL** |
| PG-REQ-063 | V01–V05 | v0.9 p17、p20 | Mac／模擬環境：FX-03 前後對照及設定測試（EVD-065）；FX-01 同場截圖（`tests/fx_scene.gd`），預警在灰階下仍可辨；FX-02 待 Owner 評分 | UNVERIFIED |
| PG-REQ-064 | 真機 | v0.9 | Mac／模擬環境：設定五項有效；同步未在真機聽證 | NOT TESTED |
| PG-REQ-065 | M0 | M0 指令 | — | BLOCKED |
| PG-REQ-070 | T08 | v0.9 | EVD-033 | UNVERIFIED |
| PG-REQ-071 | T08 | v0.9 | EVD-033；EVD-041 原生與 Web 同刻戰況一致 | UNVERIFIED |
| PG-REQ-072 | T08 | v0.9 | Mac／模擬環境：SAVE 測試；斷網及重載（EVD-062） | UNVERIFIED |
| PG-REQ-073 | 真機 | v0.9 | EVD-044：Mac Chrome 斷網啟動 | UNVERIFIED |
| PG-REQ-080 | W01 | CR-001 | EVD-050：Safari 內完成五輪戰鬥 | PASS（只限 iPhone Safari；PWA 未測） |
| PG-REQ-081 | W02 | CR-001 | 兩站逐檔雜湊一致；EVD-044 | UNVERIFIED |
| PG-REQ-082 | W01 | CR-001 | EVD-044；戰鬥畫面亦顯示版本 | UNVERIFIED |
| PG-REQ-083 | W04 | CR-001 | Mac／模擬環境：未在 iPhone 測試 | NOT TESTED |
| PG-REQ-084 | W05 | CR-001 | EVD-044 | UNVERIFIED |
| PG-REQ-085 | W06 | CR-001 | EVD-045 | UNVERIFIED |
| PG-REQ-086 | W07 | CR-001 | EVD-044、EVD-033 | UNVERIFIED |
| PG-REQ-087 | W03 | CR-001 | EVD-045，模擬觸控 | UNVERIFIED |
| PG-REQ-088 | W08 | CR-001 | EVD-044、EVD-045 | UNVERIFIED |
| PG-REQ-089 | W09 | CR-001 | EVD-046，本機資料庫 | UNVERIFIED；雲端押後（DEC-015） |
| PG-REQ-090 | W10 | CR-001 | EVD-046，本機資料庫 | UNVERIFIED；雲端押後（DEC-015） |
| PG-REQ-091 | 程式檢查 | CR-001 | 程式搜尋：瀏覽器呼叫只在 `game/platform/platform.gd` | PASS |
| PG-REQ-092 | W11 | CR-001 | CI 51813053097；版本 `3dc3696b` | PASS |
| PG-REQ-100 | REQ-100-*、web-stage-C01–C06 | GAMEPLAY-EXPANSION（DEC-019／020）：進攻模式六關 | Mac 自動化通過；iPhone 未測 | UNVERIFIED |
| PG-REQ-101 | REQ-101-* | GAMEPLAY-EXPANSION（DEC-019／020）：兵牌可補員及成九人隊 | Mac 自動化通過；iPhone 未測 | UNVERIFIED |
| PG-REQ-102 | REQ-102-* | GAMEPLAY-EXPANSION（DEC-019／020）：戰鬥中三揀一 | Mac 自動化通過；iPhone 未測 | UNVERIFIED |
| PG-REQ-103 | REQ-103-*、web-stage-E01 | GAMEPLAY-EXPANSION（DEC-019／020）：無盡守城 | Mac 自動化通過；iPhone 未測 | UNVERIFIED |
| PG-REQ-110 | REQ-110-*、tests/war.gd | GAMEPLAY-EXPANSION（DEC-019／020）：戰役地圖、反攻、失城 | Mac 自動化通過；iPhone 未測 | UNVERIFIED |
| PG-REQ-111 | REQ-111-* | GAMEPLAY-EXPANSION（DEC-019／020）：三位主將、被動及技能 | Mac 自動化通過；iPhone 未測 | UNVERIFIED |
| PG-REQ-112 | REQ-112-* | GAMEPLAY-EXPANSION（DEC-019／020）：養成、選牌、舊進度轉換 | Mac 自動化通過；iPhone 未測 | UNVERIFIED |
| PG-REQ-113 | REQ-113-*、web-stage-A06／B06／C06 | GAMEPLAY-EXPANSION（DEC-019／020）：首領戰 | Mac 自動化通過；iPhone 未測 | UNVERIFIED |
| PG-REQ-115 | REQ-115-*、FIT-* | Owner 2026-12-26：兩倍及三倍速；所有螢幕形狀不切畫面 | Mac 自動化通過；iPhone Duo 真機待確認 | UNVERIFIED |
| PG-REQ-116 | REQ-116-*、`tests/web/run.test.mjs` | DEC-021 遠征：每局路線、敵軍及寶物不同，十步至敵帥，十階難度，每日同圖 | Mac 自動化通過；iPhone 未測 | UNVERIFIED |
| PG-REQ-117 | REQ-117-*、FIT-* | DEC-021 主畫面、標誌、圖示及框；iPhone Duo 內外屏、打直打橫、開合途中不重開戰鬥 | Mac 自動化通過；真機及美術評審待 Owner | UNVERIFIED |
| PG-REQ-118 | MOVE-*、`tests/web/move.test.mjs` | Owner 2026-12-26 主畫面圖示回報衍生：進度可在 Safari、主畫面版及兩個網址之間搬移，可還原 | Mac 自動化通過；iPhone 未測 | UNVERIFIED |
| PG-REQ-119 | REQ-119-*、EVD-090 | 進攻回饋（Lead 設計，DEC-020 範圍）：敵城門按剩餘耐久逐塊破裂，歸零時門扇倒下；打中敵門不閃紅；防守時不顯示門樓；下一局城門完好 | Mac 自動化通過；iPhone 未測 | UNVERIFIED |
| PG-REQ-120 | REQ-120-*、EVD-095 | 真機流暢度證據（Lead 設計，配合 QA-GOVERNANCE）：每場戰鬥的平均每秒格數顯示於戰鬥紀錄，只存於裝置 | Mac 自動化通過；Owner 手機截圖見紀錄顯示 59 格／秒（EVD-096） | PASS |
| PG-REQ-121 | REQ-121-*、EVD-097 | 屬性及技能特效（DEC-022）：四種元素、附魔、振軍、威懾、箭雨、戰鼓、龍捲風、投石及橫掃，每種在手機大小的戰場上都一眼可辨 | Mac 自動化及畫面檢查通過；iPhone 未測 | UNVERIFIED |
| PG-REQ-122 | REQ-122-*、EVD-098 | 配樂及音效（DEC-022）用真實錄音製作，授權可公開及商用；首尾相接無縫，無爆音 | Mac 量度通過；未經人耳評審 | UNVERIFIED |
| PG-REQ-123 | 畫面檢查、EVD-099 | 主畫面、地圖、城池、卡面、主將及介面外框全套重做（DEC-022），直向及打橫都完整 | Mac 畫面檢查通過；Owner 未評審 | UNVERIFIED |
| PG-REQ-124 | REQ-123-*、EVD-100 | 戰場畫面（DEC-022）：地面、草木、石牆、屋頂及其光影由光線追蹤預先繪成，兵、影、火把及敵方城門保持實時；兩個場景、兩個方向、直向及打橫都有 | Mac 自動化及畫面檢查；Owner 未評審 | UNVERIFIED |
| PG-REQ-125 | tests/check_mesh.py、EVD-101 | 人物卡面、敵軍圖及主將圖用完整人頭模型：皮膚、眼、眉、鬍鬚逐條繪成；兵的頭盔、靴及裙腳無離空、穿插或拉扯 | Mac 畫面及模型檢查；Owner 未評審 | UNVERIFIED |
| PG-REQ-126 | REQ-126-every-soldier-has-a-shadow、EVD-102 | 在所有螢幕比例下，由城門至敵軍出場位的每個兵都有投影；兵走入樹蔭或牆影時身上隨之變暗 | Mac 自動化及畫面檢查；Owner 未評審 | UNVERIFIED |
| PG-REQ-127 | REQ-127-effects-throw-light、EVD-104 | 火、雷、冰、法術及爆炸會照亮附近的地面、城牆及士兵；同時最多八盞；「減少閃光」會減弱；特效完結後光亦消失 | Mac 自動化及畫面檢查；iPhone 流暢度未量度；Owner 未評審 | UNVERIFIED |
| PG-REQ-128 | REQ-128-no-haze-on-soldiers、EVD-105 | 遠處及近處的兵、閘門與投石車，對比和色彩與地面一致，不蒙灰霧 | Mac 自動化及畫面檢查；Owner 未評審 | UNVERIFIED |
| PG-REQ-129 | REQ-129-pages-have-a-picture、EVD-106 | 主頁、戰前情報、軍營、設定、戰鬥紀錄及遠征的背景鋪滿全螢幕，不出現全黑半截；這些頁面不在背後運行 3D 戰場 | Mac 自動化及畫面檢查；Owner 未評審 | UNVERIFIED |
| PG-REQ-130 | 八張場景圖（樹林／石堡 × 守／攻 × 直／橫）、EVD-106 | 木材有木紋、旗有褶及徽記、瓦片逐塊疊起，瓦片之間不露空洞；直屏及內屏橫放均無缺圖 | Mac 畫面檢查；Owner 未評審 | UNVERIFIED |
| PG-REQ-131 | REQ-131-the-fallen-leave-no-shards、REQ-131-arrows-are-arrows、EVD-107 | 陣亡的兵貼平後隨塵土消失，地面不留豎起的碎片；飛箭有箭桿、箭頭及羽毛；兵的背光面保留層次，不全黑 | Mac 自動化及畫面檢查；Owner 未評審 | UNVERIFIED |
| PG-REQ-132 | REQ-132-a-stone-lands-without-fire、REQ-132-broken-stone-clears-away、EVD-108 | 投石落地以塵柱、向外滾動的塵及會彈跳的實體碎石表現，不出現火球；碎石其後消失，新一局不留上一局的碎石 | Mac 自動化及畫面檢查；Owner 未評審 | UNVERIFIED |
| PG-REQ-133 | REQ-133-banner-leaves-the-buttons-free、REQ-133-stars-land-one-by-one、REQ-133-provisions-are-provisions、EVD-109 | 戰鬥提示橫額在直屏不遮蓋暫停及加速按鈕；勝負已分即收起提示；勝利畫面有金光、立體金星逐粒落下及戰利逐步累計；糧草以糧袋表示；攻城時我軍突破的路不以紅色表示 | Mac 自動化及畫面檢查（直屏、橫屏、內屏）；Owner 未評審 | UNVERIFIED |
| PG-REQ-134 | REQ-134-every-event-has-its-scene、EVD-109 | 遠征地圖有地形及道路，已走、可走及其他路線可分辨；每種途中事件及敵軍有自己的場景圖；凱旋畫面有金光及戰利累計 | Mac 自動化及畫面檢查（直屏、內屏）；Owner 未評審 | UNVERIFIED |
| PG-REQ-135 | REQ-135-every-fire-reads-the-right-picture、REQ-133-banner-leaves-the-buttons-free、EVD-110 | 爆炸及煙塵以流體模擬逐格渲染；火把及主畫面火盆讀取正確的圖；提示橫額在直屏不遮蓋剛入場的敵將；同隊士兵的身高、企位、布色及金屬色有分別，不影響戰鬥規則；連環閃電為連續分叉的電弧，冰柱有內部裂紋 | Mac 自動化及畫面檢查（直屏）；Owner 未評審；iPhone 開支未量度 | UNVERIFIED |
| PG-REQ-136 | 畫面檢查、EVD-111 | 近身打鬥可看出誰在出手及誰中招：揮刀弧光、盾牌擋格火花、中招後仰；不影響戰鬥規則 | Mac 畫面檢查（直屏），未有專屬自動測試；Owner 未評審 | UNVERIFIED |
| PG-REQ-137 | REQ-137-the-field-shows-who-won-gate-fell、REQ-137-the-field-shows-who-won-gate-held、EVD-111 | 勝負一刻在戰場上看得出：破門、湧入、守軍倒下，或守軍歡呼、敵軍撤走；鏡頭推近；不改擊倒數、城門數值及結果；輕觸可跳過 | Mac 自動化及畫面檢查（直屏）；輕觸跳過未有專屬自動測試；Owner 未評審 | UNVERIFIED |
| PG-REQ-138 | REQ-138-commander-is-announced、REQ-138-the-eye-stays-inside-the-painted-field、REQ-138-a-touch-gives-the-field-back、REQ-138-banner-leaves-the-commander-s-strength-in-sight、EVD-112 | 首領出場有自己的鏡頭及名號，輕觸即取回控制；直屏的提示橫額不遮蓋首領血條及名字；鏡頭不越過預先繪製的戰場範圍；不影響戰鬥規則 | Mac 自動化及畫面檢查（直屏、橫屏、內屏兩向）；Owner 未評審 | UNVERIFIED |
| PG-REQ-139 | REQ-139-more-men-more-noise、REQ-139-the-din-swells-and-dies、REQ-139-the-din-is-a-loop | 戰場有群眾廝殺底聲，隨交戰人數升降，停戰、暫停或關閉音效即靜；勝利有歡呼，首領出場有低吼；素材為公有領域或 CC0 錄音 | Mac 自動化及頻譜數據；全程靜音測試，沒有人耳試聽；Owner 未評審 | UNVERIFIED |
| PG-REQ-140 | REQ-140-cells-in-danger-glow-until-struck、REQ-140-the-arc-follows-the-blow、EVD-113 | 地面警告畫成燒紅的石縫及落石的影，範圍與規則一致；被兵遮住的格有紅光及四角標記；橫掃的刀光朝攻擊方向 | Mac 自動化及畫面檢查（直屏）；Owner 未評審 | UNVERIFIED |
| PG-REQ-141 | REQ-141-*（15 項）、EVD-114 | 守方可在城外敵路擺放拒馬、火油、陷坑；輕觸換款、拖放建造；存檔及重播一致；進攻模式不可用 | Mac 自動化及畫面檢查（直屏）；Owner 未評審 | UNVERIFIED |
| PG-REQ-142 | REQ-142-*（6 項）、EVD-115 | 守方格仔有高台、泉水、碎石，各有不同效果；進攻模式不可有 | Mac 自動化及畫面檢查（直屏）；Owner 未評審 | UNVERIFIED |
| PG-REQ-143 | REQ-143-*（5 項）、EVD-115 | 盾牆、掩護、共鳴三種陣法相鄰即生效，離開即失效，地面有光帶 | Mac 自動化及畫面檢查（直屏）；Owner 未評審 | UNVERIFIED |
| PG-REQ-144 | REQ-144-*（8 項）、EVD-116 | 九人弓隊、盾隊可二選一進化，每隊一次；存檔保留 | Mac 自動化及畫面檢查（直屏）；Owner 未評審 | UNVERIFIED |
| PG-REQ-145 | REQ-145-*（9 項，六種螢幕）、EVD-116 | 棄卡區不與十格、手牌及按鈕重疊；指住格仔時不會棄卡；須停留才生效 | Mac 自動化及畫面檢查（直屏）；iPhone 未確認 | UNVERIFIED |
| PG-REQ-146 | REQ-146-*（1 項）、頁面檢查 | 主畫面及暫停選單可打開「兵法」，列出工事、地形、陣法及進化的用法 | Mac 自動化及畫面檢查（直屏、橫屏）；Owner 未評審 | UNVERIFIED |
| PG-REQ-147 | EVD-117（前後對照圖） | 火箭隊齊射不會用濃煙遮住戰場；餘燼為灰色；火焰底部不是平切；陣法以幼線顯示 | Mac 畫面檢查（直屏）；Owner 未評審 | UNVERIFIED |
| PG-REQ-148 | EVD-118（前後對照圖） | 斧兵及巨漢的皮膚有肌肉起伏、膚色差及污漬；紅布在陽光下為磚紅色而非螢光紅；戰場陰影保留可見細節，不是死黑 | Mac 畫面檢查（直屏）；Owner 未評審 | UNVERIFIED |
| PG-REQ-149 | TST：`tests/app_tests.gd` REQ-149 | 守城、攻城、大將登場各有自己的音樂，轉換時平滑交接；關閉音樂後完全靜止 | 自動測試；Owner 未試聽 | UNVERIFIED |
| PG-REQ-150 | EVD-119（畫面對照） | 盔甲有凹痕、刮痕及銹漬；受戰鼓影響的士兵不會過亮 | Mac 畫面檢查（直屏）；Owner 未評審 | UNVERIFIED |
| PG-REQ-151 | TST：`tests/app_tests.gd` REQ-151 | 射箭、擊中、兵器碰撞、倒地各有七個錄音，不會連續重複同一個 | 自動測試；Owner 未試聽 | UNVERIFIED |
| PG-REQ-152 | EVD-120（卡面全套圖） | 卡牌、敵軍及主將圖與戰場上的士兵用同一套材質；城樓屋頂為石瓦色 | Mac 畫面檢查；Owner 未評審 | UNVERIFIED |
| PG-REQ-153 | EVD-121（地圖及事件圖） | 戰役地圖有雲影、薄霧及混合林色，屋頂與河水不鮮艷；遠征遇敵圖用新材質，面部看得清 | Mac 畫面檢查；Owner 未評審 | UNVERIFIED |
| PG-REQ-154 | EVD-122（攻城畫面） | 城門、城牆及屋頂屬同一座舊城：有水漬、苔痕及褪色；攻城關我方藍布不呈粉藍 | Mac 畫面檢查；Owner 未評審 | UNVERIFIED |
| PG-REQ-155 | TST：`tests/battle_tests.gd` REQ-155；EVD-123 | 攻城關同一路連續出兵時，後隊排在前隊後面入場，不重疊；軍力不足的卡仍看得清兵種 | 自動測試；Mac 畫面檢查 | UNVERIFIED |
| PG-REQ-156 | EVD-124（要塞畫面及出圖時間） | 要塞地面不見重複圖案，士兵與地面分得清；火把照亮石面而非蓋上色霧 | Mac 畫面檢查；Owner 未評審 | UNVERIFIED |
| PG-REQ-157 | EVD-125（森林路面及出圖時間） | 森林路面看得出有人車走過：有車轍、濕土及草邊；遠征事件圖與戰場材質一致；選兵路時揀中的卡文字清楚 | Mac 畫面檢查；Owner 未評審 | UNVERIFIED |
| PG-REQ-158 | TST：`tests/battle_tests.gd` REQ-158；EVD-126 | 戰場留下焦土、落箭及跌低兵器，數量有上限，會慢慢消失；佈陣格保持清楚；不影響規則 | 自動測試；Mac 畫面檢查 | UNVERIFIED |
| PG-REQ-159 | TST：REQ-159；EVD-126 | 行軍有腳步聲，人多及近則大聲；遠處打鬥較細聲 | 自動測試；未有人試聽 | UNVERIFIED |
| PG-REQ-160 | TST：REQ-160；EVD-126（出圖時間） | 各關有不同時辰或天氣（晴、霧、黃昏、雨、夜），相鄰兩關不同；只改畫面及聲音；任何天氣下敵我分得清 | 自動測試；Mac 畫面檢查；Owner 未評審 | UNVERIFIED |
| PG-REQ-161 | EVD-127（戰前頁畫面） | 戰前情報頁以該關戰場及天色作背景，並寫明天色；遠征「大霧」一戰必定有霧 | Mac 畫面檢查；Owner 未評審 | UNVERIFIED |
| PG-REQ-162 | EVD-127 | 雨天間中有遠雷：天空微亮，雷聲稍後才到；開啟「減少閃動」時不閃；火把有火星，日間有浮塵，森林夜戰有螢火 | Mac 畫面檢查；雷聲未有人試聽 | UNVERIFIED |
| PG-REQ-163 | EVD-129（近鏡圖） | 技能特效近看沒有切邊、硬邊圓圈或互相遮蓋；日夜雨天都看得清 | Mac 畫面檢查；Owner 未評審 | UNVERIFIED |
| PG-REQ-164 | EVD-130（特效及三種比例圖） | 箭雨、龍捲風、戰鼓、回血及震懾融入戰場；打橫時選單頁不貼屏邊 | Mac 畫面檢查；真機未確認 | UNVERIFIED |
| PG-REQ-165 | `tests/app_tests.gd` REQ-165 三項 | 技能音效各有三個錄音；短音效不長期佔用發聲位；日、夜、雨各有環境聲 | 自動測試；聽感由 Owner 評審 | UNVERIFIED |
| PG-REQ-166 | `tests/battle_tests.gd`、`tests/app_tests.gd` REQ-166；EVD-131 | 守方可把一隊兵拖出城外作戰，到時自動回城，輕觸可提早收兵；存檔及重播一致 | 自動測試及 Mac 畫面檢查；Owner 未評審 | UNVERIFIED |
| PG-REQ-167 | 同上 REQ-167；EVD-131 | 路上出現物資，站住片刻即得，敵人在旁不可取；攻守兩方都有 | 自動測試及 Mac 畫面檢查；Owner 未評審 | UNVERIFIED |
| PG-REQ-168 | `tests/app_tests.gd` REQ-168；EVD-132 | 未試過出城的玩家看到由部隊到物資的手勢指引，做過一次後不再出現 | 自動測試及 Mac 畫面檢查 | UNVERIFIED |
| PG-REQ-169 | `tests/battle_tests.gd` REQ-169 | 敵軍行過物資累計 2 秒會搶走，地面紅圈顯示進度 | 自動測試；Owner 未評審 | UNVERIFIED |
| PG-REQ-170 | `tests/battle_tests.gd` REQ-170 | 遠征有三件寶物專為出城及物資而設（夜襲營、輜重營、戰利車） | 自動測試；Owner 未評審 | UNVERIFIED |
| PG-REQ-171 | `tests/battle_tests.gd`、`tests/app_tests.gd` REQ-171；EVD-133 | 攻城方一個按鈕令全軍在弓箭射程外集結，再按一次一齊加速衝鋒；重播一致；守方沒有此按鈕 | 自動測試及 Mac 畫面檢查；Owner 未評審 | UNVERIFIED |
| PG-REQ-172 | `tests/realm_tests.gd` REQ-172 | 爭霸：村民採集三種資源，可隨時調動 | 規則自動測試通過；畫面未做 | UNVERIFIED |
| PG-REQ-173 | `tests/realm_tests.gd` REQ-173 | 爭霸：以資源訓練部隊，受時代、上限及隊伍長度限制，可取消退款 | 規則自動測試通過；畫面未做 | UNVERIFIED |
| PG-REQ-174 | `tests/realm_tests.gd` REQ-174 | 爭霸：三個時代，每次升級二選一地標 | 規則自動測試通過；畫面未做 | UNVERIFIED |
| PG-REQ-175 | `tests/realm_tests.gd` REQ-175 | 爭霸：槍剋騎、騎剋弓、弓剋槍、盾擋箭 | 規則自動測試通過；畫面未做 | UNVERIFIED |
| PG-REQ-176 | `tests/realm_tests.gd` REQ-176 | 爭霸：部隊可派往戰場任何位置，亦可脫離戰鬥 | 規則自動測試通過；畫面未做 | UNVERIFIED |
| PG-REQ-177 | `tests/realm_tests.gd` REQ-177 | 爭霸：以主城、據點或時限分勝負；電腦不作弊；可存檔續玩 | 規則自動測試通過 | UNVERIFIED |
| PG-REQ-178 | `tests/arena_tests.gd` REQ-178 | 爭霸：以一指操作：按卡訓練、拖部隊前往／採集／佔點／攻城、升級二選一地標、號角令全軍 | 自動觸控測試通過；iPhone 未試 | UNVERIFIED |
| PG-REQ-179 | `tests/arena_tests.gd` REQ-179 | 爭霸首局以三步引導（訓練、佔點、升級），做到先進下一步 | 自動測試通過 | UNVERIFIED |
| PG-REQ-180 | `tests/arena_tests.gd` REQ-180 | 爭霸暫停或離開後可由主選單接續同一局 | 自動測試通過 | UNVERIFIED |
| PG-REQ-181 | `tests/arena_tests.gd` REQ-181 | 爭霸由主選單入口、選對手、開戰至勝負結算；記錄最快勝利時間 | 自動測試通過；真人未玩完整一局 | UNVERIFIED |
| PG-REQ-182 | `tests/realm_tests.gd` REQ-182、REQ-177 | 爭霸：兩端公平（同兵種對戰不偏任何一方）；據點六分鐘後才可取勝，之前只給金；主城為主要贏法 | 自動測試通過；平衡只有電腦對電腦結果，真人未玩 | UNVERIFIED |
| PG-REQ-183 | `tests/arena_tests.gd` REQ-183 | 爭霸結算給金（入同一個金庫；首次戰勝每個對手另加；落敗但打滿三分鐘亦有少量），勝後可直接挑戰下一個對手，敗後顯示一句最相關的改進提示；存檔合併保留紀錄 | 自動測試及 Mac 畫面檢查；金額未經真人遊玩調校 | UNVERIFIED |
| PG-REQ-184 | `tests/arena_tests.gd` REQ-184 | 爭霸：割麥、伐木、採金各有聲音及碎屑；採集地與據點上浮現實際收入；配樂隨戰況轉換（平時、交戰、主城危急） | 自動測試及 Mac 畫面檢查；聲音未有人聽過 | UNVERIFIED |
| PG-REQ-185 | `tests/realm_tests.gd` REQ-185 | 爭霸：在最剋制敵方現有兵種的可訓練部隊卡上標「剋敵」；敵軍少於兩隊或沒有明顯剋制時不標；引導未完成時不出現 | 自動測試及 Mac 畫面檢查 | UNVERIFIED |
| PG-REQ-186 | `tests/realm_tests.gd`、`tests/arena_tests.gd` REQ-186 | 爭霸第二張圖「渡口」：河流橫隔，步騎只可經兩處淺灘過河，弓手可隔河放箭，據點在淺灘上；選圖會記住，每張圖各有最佳時間；舊規則的未完戰局不能接續時會清除並返回主選單 | 自動測試及 Mac 畫面檢查；真人未玩 | UNVERIFIED |
| PG-REQ-187 | `tests/realm_tests.gd` REQ-187 | 爭霸：重複下達相同（相距 1.6 內）命令不會令交戰中的部隊停手；新目的地則立即脫離前往 | 自動測試通過 | UNVERIFIED |
| PG-REQ-188 | `tests/realm_tests.gd`、`tests/arena_tests.gd` REQ-188 | 爭霸兩級難度：初陣（敵方採集 65%、決策較慢、較遲升級及進攻；賞金減半，新玩家預設）與交鋒（敵我條件相同）；選擇會記住，紀錄分開 | 自動測試通過；真人未玩 | UNVERIFIED |
| PG-REQ-189 | `tests/realm_tests.gd` REQ-189 | 爭霸：一方沒有村民又買不起時，主城免費派出一隊（雙方相同），戰局不會卡死 | 自動測試通過 | UNVERIFIED |
| PG-REQ-190 | `tests/realm_tests.gd` REQ-190 | 爭霸：四分鐘後對方佔盡據點，己方主城即「被圍」：箭少一半、受創加倍；奪回一處即解除 | 自動測試及 Mac 畫面檢查 | UNVERIFIED |
| PG-REQ-191 | `tests/realm_tests.gd` REQ-191、`tests/dangling.py` | 爭霸：每一種士兵奉命攻城時都會傷及主城 | 自動測試通過 | UNVERIFIED |
| PG-REQ-192 | `tests/realm_tests.gd` REQ-192、`tests/web/realm_whole.mjs` | 爭霸：100 金可換 60 糧或木（有市集換 80），糧木不足而有金時資源欄會提示；新村民自動前往最短缺的資源 | 自動測試及瀏覽器整局試玩 | UNVERIFIED |
| PG-REQ-193 | `tests/arena_tests.gd` REQ-193 | 爭霸「玩法」頁：戰局規則、六種兵的剋制、四座地標；可由選對手頁及暫停頁打開 | 自動測試及 Mac 畫面檢查（直、橫） | UNVERIFIED |
| PG-REQ-194 | `tests/arena_tests.gd` REQ-194 | 爭霸：每張圖的每個對手有固定天色（黃昏、晴、雨、霧、夜），只改畫面及聲音，不改規則 | 自動測試及 Mac 畫面檢查 | UNVERIFIED |
| PG-REQ-195 | `tests/realm_tests.gd`、`tests/arena_tests.gd` REQ-195 | 爭霸「霸業」：連戰六場，每勝一場三項國策選一（共十項，整段有效）；敗一場失一面軍旗，三面失盡即終；後段敵人亦有國策；可中途離開及接續 | 自動測試及 Mac 畫面檢查 | UNVERIFIED |
| PG-REQ-196 | Mac 連續畫面檢查 | 爭霸騎兵近戰：馬站定發力，騎手收槍再刺出，命中時刻與規則一致；騎兵之間及與敵兵保持距離 | Mac 畫面檢查 | UNVERIFIED |
| PG-REQ-197 | `tests/realm_tests.gd`、Mac 畫面檢查 | 爭霸戰場加大（Owner：「地圖可以拉大d」「而家太近」）：由 16×8 改為 22×11，鏡頭按比例拉遠；每方多一處較前線的金礦；行軍速度加 15% | 自動測試及 Mac 畫面檢查 | UNVERIFIED |
| PG-REQ-198 | `tests/arena_tests.gd` REQ-198 | 爭霸每隊士兵頭頂有兵種徽章，圓環顯示剩餘體力，藍為我方、紅為敵方，互不重疊；士兵按天色提亮；草地黑點柔化 | 自動測試及 Mac 畫面檢查 | UNVERIFIED |
| PG-REQ-199 | `tests/arena_tests.gd` REQ-199 | 連破：短時間內連續擊倒 8、18、32 個敵人，戰場顯示數字及名號，配鼓聲、震動；所有模式適用；「減少閃動」設定下不跳動 | 自動測試及 Mac 畫面檢查 | UNVERIFIED |
| PG-REQ-200 | Mac 畫面檢查 | 守城、進攻各模式：士兵按天色提亮；雨天及夜晚地面調亮；跌落的盾牌不再是純紅圓餅；燒痕及屍土痕重疊不再變成黑漬 | Mac 畫面檢查 | UNVERIFIED |
| PG-REQ-201 | `tests/realm_tests.gd` REQ-201；`tests/web/realm_whole.mjs` | 爭霸箭塔（DEC-025 範圍內擴展）：佔住的據點可用 90 木起箭塔，7 秒落成；射擊走近的敵人，據點被奪所需時間加倍；據點失守時倒下；電腦對手按同一規則起塔 | 自動測試及本機瀏覽器觸控 | UNVERIFIED |
| PG-REQ-202 | `tests/realm_tests.gd` REQ-202 | 爭霸收尾：電腦對手被圍，且兵力連續 20 秒不足對方 15%，即開城投降；主城受襲時先練兵、後補村民 | 自動測試及本機瀏覽器 | UNVERIFIED |
| PG-REQ-203 | `tests/realm_tests.gd` REQ-203；`tests/web/realm_whole.mjs` | 爭霸戰技（DEC-025 範圍內擴展）：每座地標帶一招（箭樓霜雨、鑄造坊天火、武館驚雷、市集犒軍），拖到戰場施放，落招前 1.1 秒地面有預警，冷卻 50 秒；電腦對手按同一規則使用 | 自動測試、Mac 畫面及本機瀏覽器觸控 | UNVERIFIED |
| PG-REQ-204 | `tests/realm_tests.gd`、`tests/arena_tests.gd` REQ-204；`tests/web/realm_whole.mjs`（LAND=雪嶺） | 爭霸第三幅地圖「雪嶺」：雪林、落雪、四個據點，雙方對稱；霸業六戰其中兩戰在此 | 自動測試、Mac 畫面及本機瀏覽器 | UNVERIFIED |
| PG-REQ-205 | `tests/realm_tests.gd` REQ-205 | 背水一戰：一分鐘後，兵力少於對方一半的一方練兵快八成、軍費減四分一，回復七成即止；主城箭 7 支、每支 11 傷、射程 4.8 | 自動測試；45 場同打法電腦對戰，我方 19 勝（小樣本） | UNVERIFIED |
| PG-REQ-206 | `tests/realm_tests.gd` REQ-206 | 修正：號角全軍出擊可直達側邊據點；排陣左右次序按陣營對稱 | 自動測試 | UNVERIFIED |
| PG-REQ-207 | `tests/arena_tests.gd` REQ-207；`tests/web/stages.test.mjs`（A03、C03） | 雪林場景：守城 A03、B03，進攻 C02、C03，及遠征第三至第五站在積雪山路作戰；落雪，不落雨 | 自動測試、Mac 畫面及本機瀏覽器 | UNVERIFIED |
| PG-REQ-208 | `tests/arena_tests.gd` REQ-208 | 主將技能「振軍」「懾敵」「箭雨」施放時有全場級特效、音效；只影響畫面，不改規則 | 自動測試及 Mac 畫面 | UNVERIFIED |
| PG-REQ-209 | `tests/arena_tests.gd` REQ-209；`tests/web/stages.test.mjs`（B04、C04） | 長橋場景：守城 A05、B04、死守 E01，進攻 C04，遠征第六、七站；守軍在橋頭岸上，敵軍過橋；河水流動，有河水聲，雪地有風聲 | 自動測試、Mac 畫面及本機瀏覽器 | UNVERIFIED |
| PG-REQ-210 | `tests/arena_tests.gd` REQ-210 | 撞落河：長橋上貼橋邊的小兵被騎兵衝鋒或旋風掃中，即翻過石欄落水陣亡；巨漢、主帥及岸上士兵不受影響；只在長橋生效 | 自動測試及 Mac 畫面 | UNVERIFIED |
| PG-REQ-211 | `tests/arena_tests.gd` REQ-211；`tests/web/stages.test.mjs`（A06、C06） | 焚城場景：三場首領戰 A06、B06、C06 及遠征末段首領戰；瓦頂燒穿、碎石、火堆、黑煙、飛灰及火聲；火焰位置與底圖一致，不進入可擺兵的格 | 自動測試、Mac 畫面及本機瀏覽器 | UNVERIFIED |
| PG-REQ-212 | `tests/web/update.test.mjs` REQ-212、W06 | 更新時只下載有變的檔案及遊戲包內有變的部分；砌合後核對整個檔案的 SHA-256；主機不支援分段或核對不符時改為完整下載；舊版本在完成前照常可玩 | 自動測試（本機 Chrome）；WebKit 及 Chromium 對 GitHub Pages 的分段下載已核對 | UNVERIFIED |
| PG-REQ-213 | `tests/realm_tests.gd` REQ-213；`tests/web/realm_whole.mjs` | 爭霸主將：城鎮時代起可請，每方同時只有一位；揮砍成扇形，圈內我軍攻擊多兩成、受創少一成半；陣亡則對方得 100 金，可再請；敵方同樣規則 | 自動測試、Mac 畫面及本機瀏覽器 | UNVERIFIED |
| PG-REQ-214 | `tests/arena_tests.gd` REQ-214；`tests/web/stages.test.mjs`（A04、B05、C05） | 石城大街：A04、B05、C05 改為有大石板車路、路邊細石、路緣、木桶、木箱、布袋、布棚及雜草的街道；雜物不進入可擺兵的格；黃昏時地面不再偏紅，紅甲敵軍可清楚分辨 | 自動測試、Mac 畫面及本機瀏覽器 | UNVERIFIED |
| PG-REQ-215 | `tests/web/stages.test.mjs`（A01、A02、B01、B02、C01）；畫面檢查 | 林間古道：五個森林關卡的路面改為半埋泥中的古石路，有落葉、木欄、野花、倒木及里程碑；士兵、戰利品及障礙仍可清楚分辨 | Mac 畫面及本機瀏覽器 | UNVERIFIED |
| PG-REQ-216 | `tests/arena_tests.gd` REQ-216；`tools/pipeline/weight.py` 的量度 | 戰鬥音效重造：兵器聲不再只有尖聲，重擊有中低音，並有場地回響（重擊類為立體聲）；聽感響度不變；重擊時音樂讓位，一秒內回復 | 自動測試及聲音量度；未有人聽過 | UNVERIFIED |
| PG-REQ-217 | `tests/app_tests.gd` REQ-217；Mac 截圖 | 爆炸及塵土重新以流體模擬並按溫度上色；冰、雷、奧術、恐懼、落石命中時地面有煙塵或衝擊反應；大量同時命中時特效數量不超上限 | 自動測試及截圖目視；手機流暢度未知 | UNVERIFIED |
| PG-REQ-218 | `tests/realm_tests.gd` REQ-218；`tests/web/realm_whole.mjs` | 爭霸商隊（DEC-025 範圍內擴展）：約兩分鐘一次有貨車橫過戰場中線；單方部隊圍住三秒即得，貨車自動駛返該方主城，途中可被奪回，入城得糧木金各 90；電腦對手按同一規則爭奪；渡口地圖因河流阻路而沒有商隊 | 自動測試、Mac 畫面及本機瀏覽器 | UNVERIFIED |
| PG-REQ-219 | `tools/pipeline/orchestra.py`；頻譜、強弱及接駁位量度 | 四首配樂重造：弦樂及圓號由獨奏改為多人合奏，每首有由細到大的起伏，回響加長，補回低音並加低音泛音供細喇叭播放；循環接駁位沒有爆音；曲調不變 | 聲音量度；未有人聽過 | UNVERIFIED |
| PG-REQ-220 | `tests/realm_tests.gd` REQ-220；`tests/web/realm_whole.mjs` | 爭霸高草埋伏（Owner 2026-12-30「甚至可以埋伏係草叢」）：每圖六片高草，雙方對稱；步兵、弓手、盾兵全隊入草即隱藏，敵方不能瞄準、看見或計算；敵人走近或自己出手即現身，突襲後三秒內傷害 ×1.8；騎兵、巨漢、投石車及主將不能藏；電腦對手按同一規則 | 自動測試、Mac 畫面及本機瀏覽器 | UNVERIFIED |
| PG-REQ-221 | `tests/realm_tests.gd`；`tests/web/realm_whole.mjs` | 爭霸戰場加大（Owner 2026-12-30「藍色可否再下移」「戰場空間感要大先有戰術」）：長 22→28、闊 11→13，據點、礦、林、田及商隊路線相應拉開，行軍速度加一成；我方主城移低至卡牌上方 | 自動測試、Mac 畫面及本機瀏覽器 | UNVERIFIED |
| PG-REQ-222 | 畫面檢查 | 爭霸三張地圖重畫：彎曲小徑、深淺不一的草地、野花、石堆、樹樁，高草為立體並隨風擺動 | Mac 畫面及本機瀏覽器 | UNVERIFIED |
| PG-REQ-223 | 畫面檢查 | 爭霸地標融入戰場：大小按主城比例，腳下有踩實泥地，市集為條紋布棚，雪嶺的地標有積雪而仍可分辨陣營顏色 | Mac 畫面（草地及雪地） | UNVERIFIED |
| PG-REQ-224 | 畫面檢查；`tests/web/realm_whole.mjs`（無頁面錯誤） | 爭霸突襲特效：伏兵衝出時高草向外散開，草屑、塵土、陣營色衝擊波及聲音同時出現，傷害加成期間腳步起塵；任何部隊在高草中走動會揚起少量草屑，是看不見的敵人唯一的跡象 | Mac 畫面及本機瀏覽器 | UNVERIFIED |
| PG-REQ-225 | 畫面檢查 | 爭霸主城有生氣：底部漸變收短，我方主城不再被遮暗；城鎮時代起城門前有兩個火盆，鑄造坊煙囪出煙 | Mac 畫面（草地及雪地） | UNVERIFIED |
| PG-REQ-226 | `tests/realm_tests.gd` REQ-226 | 爭霸騎兵衝鋒：連續跑動 2.6 以上即加速三成，首擊傷害 ×1.6、撞退並波及旁人（×0.4）；撞上槍兵則無加成並自受一擊；停步即重新計算；雙方同一規則；「交鋒」難度的電腦騎兵會主動衝擊視線內沒有槍兵保護的弓手及投石砲 | 自動測試、Mac 畫面及本機瀏覽器 | UNVERIFIED |
| PG-REQ-227 | 畫面檢查 | 爭霸交戰畫面：兩軍初次接觸有塵土、火花、震動及兵器聲，交戰中地面持續起塵；煙塵底邊不再切平 | Mac 畫面及本機瀏覽器 | UNVERIFIED |
| PG-REQ-228 | `tests/app_tests.gd` REQ-228 | 手機吃力時減塵：3D 畫面因慢而降低像素後，塵土減至六成，再降減至三成半；空中塵土有總上限；兵數、動作、火花及火焰不減 | 自動測試；iPhone 流暢度未知 | UNVERIFIED |
| PG-REQ-229 | `tests/arena_tests.gd` REQ-198；畫面檢查 | 爭霸兵種圓章懸在隊伍頭頂後方並有小尖指向隊伍，不再遮住士兵 | 自動測試及 Mac 畫面 | UNVERIFIED |
| PG-REQ-230 | 畫面檢查 | 士兵布料不再似塑膠：元素弓手戴素色羊毛兜帽、衣料改深色且不自發光，元素由圖章及光點分辨；重盾兵由白色改鐵灰；藍布壓深 | Mac 畫面 | UNVERIFIED |
| PG-REQ-231 | `tests/realm_tests.gd` REQ-231 | 爭霸攻城：奉命攻打主城的巨漢不追村民，觸及城牆即砸牆；其他士兵貼近城牆後不再離開去追村民；雙方同一規則 | 自動測試及本機瀏覽器 | UNVERIFIED |
| PG-REQ-232 | `tests/arena_tests.gd` REQ-232 | 爭霸的連續破敵數字縮小並固定在左上角，不遮住交戰及主城；守城及進攻維持原位 | 自動測試及 Mac 畫面 | UNVERIFIED |
| PG-REQ-233 | 畫面檢查 | 爭霸草地由鮮豔黃綠改為橄欖色牧草，並有乾濕深淺變化；道路、建築及積雪不受影響 | Mac 畫面（山谷、渡口、雪嶺） | UNVERIFIED |
| PG-REQ-234 | `tests/arena_tests.gd` REQ-234 | 爭霸兵種圓章遇上主城血條及時代名時移到血條上方，不被遮住 | 自動測試及 Mac 畫面 | UNVERIFIED |
| PG-REQ-235 | `tests/app_tests.gd` REQ-235 | 主將技能「箭雨」以真實箭矢模型成批斜落，逐支插地、揚塵及濺出火星，取代白色直線；同時在空中的箭有上限 | 自動測試及 Mac 畫面 | UNVERIFIED |
| PG-REQ-236 | 畫面檢查 | 士兵受普通攻擊時以輪廓閃光為主，身體保留原色，不再整個變橙；元素效果的染色不變 | Mac 畫面 | UNVERIFIED |
| PG-REQ-237 | 畫面檢查 | 進攻及爭霸中由紅染藍的我方布料改為深藍羊毛，與守城一致，仍可分辨敵我 | Mac 畫面 | UNVERIFIED |
| PG-REQ-238 | 無 | 已收回（v1.8.27 前）：進攻派牌不重複派戰鼓或落石；抽樣顯示令進攻關卡過難 | 無 | 收回 |
| PG-REQ-239 | `tests/web/rescue.test.mjs`、`tests/web/update.test.mjs` | 遊戲開啟期間主機換了新版，按更新仍會成功；大檔案分段下載，斷線只重試該段，再按會續傳；v1.8.28 之前安裝的 app 重開後取得新的更新程式；失敗時顯示原因；Chrome 及 WebKit 皆須通過 | 自動測試（真正的 v1.7.3、v1.8.26、v1.8.27 升級） | UNVERIFIED |
| PG-REQ-240 | `tests/web/fit.test.mjs` duo-open-cover-size | 摺機打開後，即使系統仍回報外屏尺寸，主畫面 app 亦填滿內屏 | 自動測試 | UNVERIFIED |
| PG-REQ-241 | `tests/realm_tests.gd` REQ-241 | 國策：六種，各有所長所短，開戰前選定，隨戰役解鎖；敵方亦有國策，關前頁列明 | 自動測試 | UNVERIFIED |
| PG-REQ-242 | `tests/realm_tests.gd` REQ-242 | 功勳二十四項、每日三道軍令、七級軍階；每項獎賞只可領一次，存檔後不變 | 自動測試 | UNVERIFIED |
| PG-REQ-243 | `tests/realm_tests.gd`、`tests/arena_tests.gd` REQ-243 | 爭霸戰役：山谷、渡口、雪嶺三章，每章五關；每關固定地形、對手、天色、難度及目標（破城、守點、奪糧車、斬將、堅守），勝一關開下一關，每關三面盾；主畫面不再有自選地形、難度及對手；第一章打通後開啟霸業 | 自動測試 | UNVERIFIED |
| PG-REQ-244 | `tests/tale_tests.gd` REQ-244、`tests/web/tale.test.mjs` | 將星傳：英雄故事模式，三位主將各一章四關，共十二關，順序解鎖；目標為破城、擊倒敵將、守住據點或堅守（[規格](HERO-STORY.md)） | 自動測試 | UNVERIFIED |
| PG-REQ-245 | `tests/tale_tests.gd` REQ-245、`tests/web/tale.test.mjs` | 玩家以手指帶領一位主將：按住跟隨、按敵人追擊；四個技能按一下自動瞄準，拖出可選位置 | 自動測試 | UNVERIFIED |
| PG-REQ-246 | `tests/tale_tests.gd` REQ-246、`tests/web/tale.test.mjs` | 主將打仗升級，最高 10 級；技能按級解鎖；2、4、6、8 級三選一天賦，選擇時戰局暫停 | 自動測試 | UNVERIFIED |
| PG-REQ-247 | `tests/tale_tests.gd` REQ-247、`tests/web/tale.test.mjs` | 敵將會隨軍、受傷撤退、再出陣，並在主將腳下放技能，落下前地面有預警圈；主將倒下後重新出陣 | 自動測試 | UNVERIFIED |
| PG-REQ-248 | `tests/tale_tests.gd` REQ-248、`tests/web/tale.test.mjs` | 將星傳進度、三面盾、賞金及未打完的一局可保存、合併及繼續 | 自動測試 | UNVERIFIED |
| PG-REQ-249 | `tests/tale_tests.gd` REQ-249、`tests/web/tale.test.mjs` | 開場及結尾對白；鏡頭跟隨主將拉近，附小地圖；直屏、橫屏、摺疊內外屏均可操作 | 自動測試 | UNVERIFIED |
| PG-REQ-250 | `tests/tale_tests.gd` REQ-250 | 將星傳三位敵將各有第二招（火路、霜牢、追雷），都有地面預警；體力低於一半時狂怒，出招更快 | 自動測試 | UNVERIFIED |
| PG-REQ-251 | `tests/tale_tests.gd` REQ-251 | 將星傳十二關全部使用有高地、坡道及崖壁的戰場；三張地圖的據點及高地雙方都可到達，路程相同 | 自動測試 | UNVERIFIED |
| PG-REQ-252 | `tests/tale_tests.gd` REQ-252 | 主將及士兵不會穿過崖壁，會自動繞到坡道 | 自動測試 | UNVERIFIED |
| PG-REQ-253 | `tests/tale_tests.gd` REQ-253 | 由高打低較重、射程較遠；由低打高較輕 | 自動測試 | UNVERIFIED |
| PG-REQ-254 | `tests/tale_tests.gd` REQ-251 | 將星傳使用開放大地圖：面積不少於舊場地三倍，主城相距不少於 26 格，鏡頭跟隨主將，小地圖可點選前往 | 自動測試 | UNVERIFIED |
| PG-REQ-255 | `tests/tale_tests.gd` REQ-255 | 每張開放地圖有四座山寨；清除後得經驗、回復體力並有一隊輕兵加入 | 自動測試 | UNVERIFIED |
| PG-REQ-256 | `tests/tale_tests.gd` REQ-256 | 鏡頭跟隨主將時，手指點的位置與地面位置一致（誤差少於 0.25 格） | 自動測試 | UNVERIFIED |
| PG-REQ-257 | `tests/tale_tests.gd` REQ-257 | 將星傳戰場內可得銀兩並購買六件裝備：只可在主城附近或重整時購買，最多三件，每件兩級；隨存檔保留 | 自動測試 | UNVERIFIED |
| PG-REQ-258 | `tests/tale_tests.gd` REQ-258 | 裝備第二級帶來獨有效果（第三擊震開敵人、重傷護體等） | 自動測試 | UNVERIFIED |
| PG-REQ-259 | `tests/tale_tests.gd` REQ-259、`tests/web/tale.test.mjs` | 軍械頁以觸控開關及購買，打開時戰局暫停；各種螢幕比例不重疊、不出界 | 自動測試 | UNVERIFIED |
| PG-REQ-260 | `tests/tale_tests.gd` REQ-260 | 寨主定時佔據中段山寨；擊倒後得銀兩及經驗，全軍傷害 +25% 共 60 秒，並有投石車及巨漢來援 | 自動測試 | UNVERIFIED |
| PG-REQ-261 | `tests/tale_tests.gd` REQ-261 | 第四章三位主將同時上陣，各有等級、技能、天賦及體力；點頭像即時換人，沒帶的會自行作戰，可召集到身邊 | 自動測試 | UNVERIFIED |
| PG-REQ-262 | `tests/tale_tests.gd` REQ-262 | 帶着的主將倒下即換到另一位；第三星以三人合共倒下次數計；中途存檔可還原三人狀態 | 自動測試 | UNVERIFIED |
| PG-REQ-263 | `tests/web/fit.test.mjs`、`fold.test.mjs`、`tests/tale_tests.gd` REQ-249 | iPhone Duo 內屏、外屏、直向、橫向、瀏覽器及已安裝：各頁按鈕不出界、不互相遮蓋；橫向戰役地圖放大並可拖動 | 自動測試及本機截圖 | UNVERIFIED |
| PG-REQ-264 | `tests/web/fit.test.mjs`（`duo-open`、`duo-turned-app`）、本機截圖 | iPhone Duo 內屏已安裝時，iOS 可能少給頁面 82 點高度（WebKit bug 313800）：所有按鈕必須完整留在可見範圍；橫向首頁左右兩欄頂部對齊，火焰不遮遊戲名 | Owner 2026-12-30 真機截圖（FAIL v1.15.0）；修正後待真機 | UNVERIFIED |
| PG-REQ-265 | 本機截圖四姿勢 × 25 頁（真機邊位數字） | iPhone Duo：時間及電量只佔右上角時，資源欄、任務欄及選單與它並排；任何按鈕、銀兩、天賦卡不得進入該角；爭霸直向時自己主城及體力條完整露出於兵種卡之上，敵城不被提示蓋住；戰役地圖鋪滿全屏 | Owner 2026-12-30 真機截圖及指示 | UNVERIFIED |
| PG-REQ-266 | `tests/tale_tests.gd` REQ-266 | 將星傳第五章「歸路」，全書二十回；護送：車旁有我軍才走、遇敵即停、可被毀、最後一車到達即勝；存檔後接續一致 | Owner 2026-12-30「繼續開發新玩法」 | UNVERIFIED |
| PG-REQ-267 | `tests/tale_tests.gd` REQ-267 | 接人：破寨救出村民，村民自行回城，到城即計數；追兵會追殺 | Owner 2026-12-30「繼續開發新玩法」 | UNVERIFIED |
| PG-REQ-268 | `tests/tale_tests.gd` REQ-268 | 點燈：守兵清光後主將站近才可點火，需時六秒，燒後永久；限時未完即敗 | Owner 2026-12-30「繼續開發新玩法」 | UNVERIFIED |
| PG-REQ-269 | 本機截圖（電話、Duo 內屏直橫） | 車、終點、糧寨及村民在戰場及小地圖上均有標示；目標進度在頂部顯示 | Owner 2026-12-30「繼續開發新玩法」 | UNVERIFIED |
| PG-REQ-270 | 電腦代打 18 局 | 爭霸 S5「天關」可以取勝：我方開局多盾兵及弓手各一隊，敵軍少一項強化及一隊盾兵 | 自主平衡（代打原先 0/18） | UNVERIFIED |
| PG-REQ-271 | `tests/tale_tests.gd` REQ-271 | 將星傳二十回均可重戰，每回一條固定規則；紀錄、賞金及存檔與正傳分開，中途離開可接續 | Owner 2026-12-30「自主決策不停產品化/升級/擴展遊戲」 | UNVERIFIED |
| PG-REQ-272 | `tests/tale_tests.gd` REQ-272 | 將星傳的勝場及擊倒計入每日軍令；功勳頁設「將星」一欄，正傳、盾數及重戰各有獎賞 | 自主修正（軍令寫明任何模式均計算） | UNVERIFIED |
| PG-REQ-273 | `tests/battle_tests.gd` REQ-273、電腦代打 | 戰役十八城佔領後各有一場「險戰」：夜間、敵軍強一成半，另加該城固定的一條規則；首勝賞金較高，地圖添赤印；不影響佔城紀錄；重播及中途接續有效 | Owner 2026-12-30「自主決策不停產品化/升級/擴展遊戲」 | UNVERIFIED |
| PG-REQ-274 | `tests/tale_tests.gd` REQ-274、`tests/web/tale.test.mjs` | 戰鬥中彈出的天賦及增益選擇，頭 0.7 秒不接受觸控並以暗色顯示，避免連續點地時誤選 | 2026-12-30 自動試玩發現四個天賦全被誤選 | UNVERIFIED |
| PG-REQ-275 | `tests/battle_tests.gd` REQ-275 | 遠征新增四種奇遇：路邊鐵匠、林中伏兵、失散糧隊、廢棄烽火台，各有取捨及自製場景圖 | Owner 2026-12-30「自主決策不停產品化/升級/擴展遊戲」 | UNVERIFIED |
| PG-REQ-276 | `tests/battle_tests.gd` REQ-276、電腦代打 | 遠征守城路線的敵帥有三種打法：投石、號角（突襲最空一路）、鐵衛（近衛在旁即回氣）；出發時地圖已標明 | Owner 2026-12-30「自主決策不停產品化/升級/擴展遊戲」 | UNVERIFIED |
| PG-REQ-277 | 五個姿勢截圖 | 屏幕打橫時遠征地圖由左至右鋪滿闊度 | Owner 2026-12-30「亦都唔好浪費空間」 | UNVERIFIED |
| PG-REQ-278 | realm_tests、arena_tests REQ-278；五個姿勢截圖 | 爭霸第四章「高原逐鹿」五關固定關卡，在 38×38 有高低、懸崖的開放地圖上打；手指拖空地移動地圖，按小地圖跳到該處，拖兵到畫面邊會自動移動，亦可直接在小地圖上下令；採集點有實物 | Owner 2026-12-30「戰場空間感要大先有戰術」「唔好只有平地」；目標「不停擴展遊戲」 | UNVERIFIED |
| PG-REQ-279 | realm_tests REQ-279 | 新勝利條件「旗功」：每個據點每秒得一分，先滿者勝；時限到時分數高者勝 | 主設計決定（DEC 之下的自主設計） | UNVERIFIED |
| PG-REQ-280 | realm_tests REQ-280；截圖 | 爭霸第五章「斷崖連營」五關，兩城斜對；新目標「焚寨」：佔入指定敵寨即焚毀，不能重佔或重建，全數焚毀即勝 | 自主設計（目標「不停擴展遊戲」） | UNVERIFIED |
| PG-REQ-281 | realm_tests REQ-281；截圖 | 新目標「護寨」：開局有三座自己的哨寨，失去可奪回，全失即敗，守到時限即勝 | 同上 | UNVERIFIED |
| PG-REQ-282 | realm_tests REQ-282；截圖 | 贏過一次霸業並攻下第四章後，霸業自動變成「帝業」：連戰八場、走遍五地，每戰目標及天色不同；未完成的舊霸業照舊規則打完 | 自主設計（目標「不停擴展遊戲」） | UNVERIFIED |
| PG-REQ-283 | arena_tests REQ-283；五個姿勢截圖 | 開放地圖上，畫面外的己方部隊在畫面邊以兵種標記顯示方向、體力及是否交戰；拖標記可直接下令，輕按跳到該處；主城受襲或據點失守時小地圖閃紅圈 | 自主設計（補足 PG-REQ-278 的可用性） | UNVERIFIED |
| PG-REQ-284 | tale_tests REQ-284；五個姿勢截圖 | 將星傳第三章全勝後開放「烽火路」：固定六場連戰，三將輪流上陣，每場戰場、目標、敵將已定；每勝一場三項加護選一，全程有效；三面軍旗，每敗失一面；進度及未打完的一場會保存 | 自主設計（目標「繼續開發新玩法」） | UNVERIFIED |
| PG-REQ-285 | 前後對照截圖；arena_tests REQ-285 | 河水沿河道流動，中間深、岸邊淺，有碎浪、反光及濕岸；涉水的士兵帶起水紋、水花及水聲；河谷戰場有流水環境聲；草叢顏色融入草地 | Owner 美術方向（UE5 質感，不要鮮豔） | UNVERIFIED |
| PG-REQ-286 | 每招施放後兩個時刻的截圖；tale_tests REQ-286；瀏覽器實際畫面 | 將星傳的突刺、衝陣、飛退、振軍、援軍、連珠各有獨立形狀及顏色的特效，一眼可分辨是哪一招，不遮住戰況 | Owner 對特效的意見（技能接近無特效） | UNVERIFIED |
| PG-REQ-287 | tale_tests REQ-287；手機及內屏橫向截圖 | 將星傳 4、8 級各選一門絕學，九門各自改變一招的打法；已學的招式有記號；讀檔後保留；沒帶的將領自行選擇 | Owner：繼續開發新玩法 | UNVERIFIED |
| PG-REQ-288 | 平地、雪地、開放地形截圖 | 爭霸的金礦在每張地圖都一眼認得（礦洞、礦車、金堆），金堆隨開採下沉，採盡消失 | Owner 美術方向 | UNVERIFIED |
| PG-REQ-289 | realm_tests REQ-289；機械人對戰；截圖 | 爭霸第六章「滄江截糧」五關，用斜河谷；新目標截船：糧船順流而下並放箭，涉水圍住可截下糧木金，走漏達上限即輸；小地圖及船上有標記 | Owner：爭霸可以繼續擴展；關卡要固定 | UNVERIFIED |
| PG-REQ-290 | 截圖；open.test 順流 | 糧船有兩名弓手及一名舵手，按實際放箭時刻拉弓；圍船的兵揮刀，船被截下時船員跳江 | Owner：特效及動作不可似玩具 | UNVERIFIED |
| PG-REQ-291 | realm_tests REQ-291、REQ-282；機械人對戰 | 帝業八場涵蓋六張地圖，第五場為斜河谷截船，第七場改在雪嶺堅守 | 自主設計（目標「不停擴展遊戲」） | UNVERIFIED |
| PG-REQ-292 | tale_tests REQ-292；機械人對戰；截圖 | 將星傳第四位主將顧滄及支線章節「鎖江」四回：鐵鎖勾人勾船、迴旋斧、擒拋、旋斧，三門絕學；第一章全勝後開放 | 自主設計（目標「不停擴展遊戲」） | UNVERIFIED |
| PG-REQ-293 | 截圖 | 四位主將在戰場上各有不同身形，岳崢與頭像一致為持大刀圓盾的巨漢 | Owner 美術方向 | UNVERIFIED |
| PG-REQ-294 | tale_tests REQ-294；截圖 | 烽火路全程可請顧滄代戰一場；若留到第六場，則與三將四人同戰：「重掛鐵鎖」得勝後開放，落敗後可留用或換回，得勝即用完 | 自主設計（目標「不停擴展遊戲」） | UNVERIFIED |
| PG-REQ-295 | 截圖 | 將星傳三名敵將各有身形、頭像及元素氣息：屠烈赤膊雙斧帶火星，寒翎鐵甲帶霜，雷煞刀盾巨漢帶電光；只改外觀，不改規則 | Owner 美術方向 | UNVERIFIED |
| PG-REQ-296 | tale_tests REQ-296；機械人對戰 | 三名敵將的普通攻擊各有特性，並在章節頁說明：屠烈親手斬一兵回復 5% 氣力；寒翎的刀刃令人走慢；雷煞每第三擊震地，先見圈後落 | 自主設計（目標「不停擴展遊戲」） | UNVERIFIED |
| PG-REQ-297 | tale_tests REQ-297；機械人對戰；瀏覽器觸控 | 合擊：主將出招打中敵陣後，該處留金圈 2.6 秒，另一主將的招式落在同處即爆發，二、三、四將逐級加重；「跟隨」時眾將自動接招；戰果頁顯示次數 | 自主設計（目標「不停擴展遊戲」） | UNVERIFIED |
| PG-REQ-298 | tale_tests REQ-298（v1.30.0、v1.33.0 的真存檔） | 未打完的將星傳及爭霸戰局在更新後可以接續；只有戰場或目標改變，或存檔結構改版，才會作廢 | 自主設計（產品化） | UNVERIFIED |
| PG-REQ-299 | tale_tests REQ-299 | 功績加入「將星傳取勝 24 回」及「合擊 50 次」 | 自主設計 | UNVERIFIED |
| PG-REQ-300 | realm_tests REQ-300；截圖 | 火攻草叢（爭霸及將星傳）：火攻技能、投石或射入草叢的箭（每箭 6%）可令草叢着火 7 秒，內裏的人現形並受傷，不分敵我；其後 60 秒為焦土，不能埋伏，之後再生 | 自主設計；回應「甚至可以埋伏係草叢」 | UNVERIFIED |
| PG-REQ-301 | realm_tests REQ-301；截圖 | 火勢：草叢燒了 3 秒，火會傳到邊緣相距 3.3 格內的草叢；雨天草濕，燒不着，並有文字提示 | 自主設計，延續 PG-REQ-300 | UNVERIFIED |
| PG-REQ-302 | realm_tests REQ-302 | 敵將（較高級的一種）在草叢邊中過埋伏，會記得該處；火攻可用而無人可打時，先燒該草叢，草內及附近有他的人則不燒 | 自主設計，延續 PG-REQ-300 | UNVERIFIED |
| PG-REQ-303 | realm_tests REQ-303；四尺寸截圖 | 功勳：草叢火燒倒 40 名敵人，賞金 400；爭霸及將星傳均計算 | 自主設計，延續 PG-REQ-300 | UNVERIFIED |
| PG-REQ-304 | realm_tests REQ-304；open.test.mjs 草中有人；機械人對戰 | 爭霸第七章「蘆葦火海」五關，用新地圖「蘆葦蕩」（38×38，曲水、兩座高台、五據點、十六叢草）；新目標：用草叢火燒倒指定人數，該兩關開戰即有天火；第三關大雨，火不能用；全部七章有 35 關，功勳加入攻下 35 關；帝業第八場改在蘆葦蕩 | Owner：爭霸可以繼續擴展；關卡要固定；「甚至可以埋伏係草叢」 | UNVERIFIED |
| PG-REQ-305 | realm_tests REQ-305 | 草中伏兵：指定草叢開戰即有敵兵隱伏，不離草；被消滅後，過一段時間會有另一隊由敵城走進未燒的草叢，並有文字提示 | Owner：爭霸可以繼續擴展；關卡要固定；「甚至可以埋伏係草叢」 | UNVERIFIED |
| PG-REQ-306 | realm_tests REQ-306；forge.test.mjs；四尺寸截圖 | 爭霸「軍備」：升至王權後，升級掣改為軍備，共三級，每級付資源後二選一（利刃／精甲、急行／擴編、破城／固城），全軍即時生效並有光效；較高級敵將在開戰 390 秒後才以餘糧打造；舊存檔可接續 | Owner：爭霸可以繼續擴展；自主設計 | UNVERIFIED |
| PG-REQ-307 | realm_tests REQ-307 | 爭霸「敵將分兵」：較高級敵將進攻時，另派一隊騎兵（無則槍兵）沿邊繞襲正在工作而守兵最少的工地，金礦優先；接近時有號角、文字及地圖提示；進行中可存檔 | Owner：爭霸可以繼續擴展；戰場空間感要大先有戰術 | UNVERIFIED |
| PG-REQ-308 | realm_tests REQ-308；bell.test.mjs；四尺寸截圖 | 爭霸「避難」：工地受威脅時其上出現按鈕，一按村民返回主城，敵人離開後自動復工 | 自主設計，配合 PG-REQ-307 | UNVERIFIED |
| PG-REQ-309 | realm_tests REQ-309；四尺寸截圖 | 爭霸「鐵血戰」：已勝的關可按每章固定的加難規則再打，敵將一律較高級；成績、賞金與戰役分開，章節圖有赤印，另加兩項功績（7 場、35 場）；可存檔接續 | Owner：玩法要再增加；固定關卡，不要設定選單 | UNVERIFIED |
| PG-REQ-344 | realm_tests REQ-344 | 爭霸第八章「草原鐵騎」五關（G1 至 G5），新地圖「大草原」；新目標「先劫得若干物資」，雙方同時競逐，敵方計分減半；草原雙方各多兩個離城較遠的採集點，讓劫掠不必貼着敵城打；帝業第六場改在大草原；帝業及鐵血戰亦適用 | Owner：「繼續開發新玩法」「唔好只有平地」 | UNVERIFIED |
| PG-REQ-345 | realm_tests REQ-345 | 第八章終關「草原王帳」：敵將定時帶兩隊親衛出城到據點巡獵，停留一段時間或重傷後回城；出城及回城均有提示，出城時在小地圖標示位置 | Owner：「自主決策不停產品化/升級/擴展遊戲」 | UNVERIFIED |
| PG-REQ-346 | 本機 Chrome 截圖對照 | 大地圖有雲影隨風移過、草地有風浪（晴、黃昏、大風及夜；雨及霧時沒有）；被劫的採集地起火冒煙，遠處可見 | Owner：美術 60/100、效果不足 | UNVERIFIED |
| PG-REQ-347 | 本機 Chrome 截圖對照 | 大地圖黃昏、夜戰及雪路減低鮮豔度：黃昏不再全幅橙色，夜戰偏暗偏藍，雪中道路似凍泥 | Owner：「好 sharp、好鮮豔、好光」 | UNVERIFIED |
| PG-REQ-348 | realm_tests REQ-348；lands.mjs 截圖 | 爭霸夜戰有視野：主城、已佔據點及採集地有火把照明，火光以外又離我軍較遠的敵軍不顯示（戰場、標記及小地圖），近我主城現身時有提示；只影響畫面，戰鬥規則不變 | Owner：「戰場空間感要大先有戰術」「甚至可以埋伏」 | UNVERIFIED |
| PG-REQ-349 | realm_tests REQ-349；fall.json 截圖 | 爭霸七關（S3、M3、M5、K1、R4、L5、G5）黃昏開戰、中途入夜：事前有提示及倒數，入夜後按 PG-REQ-348 收窄視野；存檔接續後時辰正確 | Owner：「加入隨機天氣系統？」「戰場空間感要大先有戰術」 | UNVERIFIED |
| PG-REQ-350 | realm_tests REQ-350；torch.test.mjs | 夜戰時起好的拒馬帶火把，照亮四周並顯出走近的敵軍；操作與平日起拒馬相同；出城巡獵的敵主自帶火把，夜裡仍看得見 | Owner：「戰場空間感要大先有戰術」 | UNVERIFIED |
| PG-REQ-351 | realm_tests REQ-351；raid.test.mjs | 爭霸夜襲：入夜後，我方步兵、弓手、盾兵及騎兵離開火光即潛行（標「潛」），敵方不能看見、瞄準或計算；走近火把、被敵人貼近或出手即現身，出手時有與高草埋伏相同的突襲加成；巨漢、投石車及主將不能潛行 | Owner：「戰場空間感要大先有戰術」「甚至可以埋伏」「繼續開發新玩法」 | UNVERIFIED |
| PG-REQ-352 | realm_tests REQ-352；規則頁五種螢幕截圖 | 較高級的敵將中過夜襲後，若地點在其主城一帶，會派村民到該處起帶火把的拒馬；爭霸規則頁加入夜戰及夜襲兩項 | Owner：「戰場空間感要大先有戰術」「繼續開發新玩法」 | UNVERIFIED |
| PG-REQ-353 | realm_tests REQ-353；steppe.test.mjs 雪夜劫營 | 爭霸新目標「夜襲」：在黑夜突襲敵軍達指定次數即勝，十二秒內的突襲只算一次；用於 K4（原「連營」改為「雪夜劫營」，全程黑夜），因原目標與 K1 焚寨重複 | Owner：「繼續開發新玩法」；關卡要固定 | UNVERIFIED |
| PG-REQ-354 | lands.mjs 截圖（K4 霧及風、G4 霧、F5 雨） | 入夜後來的霧、風、雨不會令戰場變回日光 | 觸控試玩發現 | UNVERIFIED |
| PG-REQ-355 | realm_tests REQ-355；steppe.test.mjs 奪頂 | 爭霸新目標「奪頂」：先累計佔住中央高台達指定秒數者勝，台上有對方士兵時不計時；用於 M4（原「箭嶺」搶旗功，該目標已用於七關） | Owner：「唔好只有平地」「繼續開發新玩法」；關卡要固定 | UNVERIFIED |
| PG-REQ-356 | camp_tests REQ-356 | 自創戰營可設 2、4、6 個玩家及小、中、大地圖，各方起點資源相等 | Owner 2027-01-01：「四個玩家、兩個玩家、六個玩家」「地圖有分唔同嘅大細」 | UNVERIFIED |
| PG-REQ-357 | camp_tests REQ-357；free.test.mjs | 自由選址建造、採集、訓練及升級，攻陷全部敵方主城即勝 | Owner 2027-01-01：「自由戰役…起嘢、升級、收集，然之後攻陷對方」 | UNVERIFIED |
| PG-REQ-358 | camp_tests REQ-358 | 陣營各有獨立科技樹、升級路線、特色兵及特色城堡 | Owner 2027-01-01：「每個陣營都有自己獨立嘅升級路線、科技樹、特別城堡兵」 | 部分完成（鐵垣、蒼狼）｜UNVERIFIED |
| PG-REQ-359 | free.test.mjs（畫面截圖，人手查看） | 自創戰營的地面、樹林、水面、資源點及建築由地圖種子即時產生，玩家顏色可分辨 | Owner 2027-01-01：不再圍繞舊排版及舊方式建造 | UNVERIFIED |
| PG-REQ-360 | camp_tests REQ-360；free.test.mjs（874×402、402×874 及 Duo 四種尺寸） | 觸控可完成揀人、建造、派工、訓練、升級、攻城；離開後可續戰；打橫時介面善用整個畫面（地圖及各兵種在左下、指令在右下），直向仍可玩 | Owner 2027-01-01：「理應係橫向界面」「善用成個畫面」「邊個人點分佈左右上下，唔係重點」（DEC-032） | UNVERIFIED |
| PG-REQ-361 | camp_tests REQ-361；free.test.mjs（PICK=四方 等） | 自創戰營開放四方、六方、中及大地圖、各自為戰或兩軍同盟；六方顏色可分；村民被屋角擋住時會繞路，工地不會永久停工 | Owner 2027-01-01：「四個玩家、兩個玩家、六個玩家」「地圖有分唔同嘅大細」 | UNVERIFIED |
| PG-REQ-362 | camp_tests REQ-362；free.test.mjs（PICK=1 赤燎,江澤） | 自創戰營第三、第四陣營：江澤貨棧生金、弓弩較強、連弩手；赤燎打中的建築續燒、火油手；各有獨立建築模型、特色城及三條科技路線 | Owner 2027-01-01：「每個陣營都有自己獨立嘅升級路線啊、科技樹啊、唔同特嘅特別城堡兵啊」 | UNVERIFIED |
| PG-REQ-363 | camp_tests REQ-363 | 新手對手的兵力上限計入排隊訓練中的部隊 | 修正 | UNVERIFIED |
| PG-REQ-364 | camp_tests REQ-364；free.test.mjs REQ-364 | 自創戰營每次升時代二選一，四個陣營各有自己的選擇，選前見到效果 | Owner 2027-01-01：「每個陣營都有自己獨立嘅升級路線」；FREE-CAMP 設計決定 6 | UNVERIFIED |
| PG-REQ-365 | camp_tests REQ-365；free.test.mjs REQ-365 | 自創戰營有高草：入草隱形、突襲加成，小地圖看得見草叢，電腦對手亦會埋伏 | Owner：「甚至可以埋伏係草叢」；FREE-CAMP 設計決定 3 | UNVERIFIED |
| PG-REQ-366 | camp_tests REQ-366；free.test.mjs wall | 自創戰營可劃線起城牆，長牆自動有城門；自己人過得，敵人要先攻破；相鄰牆格連成一道有行道及垛口的牆 | FREE-CAMP 設計決定 5；Owner：「正常人哋城牆有兩行，中間有條路先係城牆」 | UNVERIFIED |
| PG-REQ-367 | camp_tests REQ-367；free.test.mjs wall | 弓手可上己方城牆駐守：射得更遠、近戰打不到，牆塌則跌落受傷；可再落牆，存檔保留 | FREE-CAMP 城牆的延伸 | UNVERIFIED |
| PG-REQ-368 | camp_tests REQ-368；free.test.mjs burn | 赤燎可燒高草：火勢蔓延、不分敵我，燒完不能再藏人，存檔保留 | FREE-CAMP 陣營表「燒建築及草林」 | UNVERIFIED |
| PG-REQ-369 | camp_tests REQ-369；free.test.mjs cart | 江澤的商隊在主城與貨棧之間來回運金，遠路收入較高，可被截劫，存檔保留 | FREE-CAMP 陣營表「市集之間有商隊收入」 | UNVERIFIED |
| PG-REQ-370 | camp_tests REQ-370；free.test.mjs pack | 蒼狼可拆營搬走建築（主城及牆除外），途中可被截毀；王帳在途中不算敗，存檔保留 | FREE-CAMP 陣營表「建築可拆營搬走」「可移動的王帳」 | UNVERIFIED |
| PG-REQ-371 | saga_tests REQ-371；saga.test.mjs | 演義戰役為固定章節，有自己的地形、關隘及兵馬，不設設定選單 | DEC-033；Owner 2027-01-01：「加入一個《三國演義》類似咁嘅模式」 | UNVERIFIED |
| PG-REQ-372 | saga_tests REQ-372；saga.test.mjs | 武將帶隊，有獨立造型、體力及絕技；我方武將受傷後可歸隊 | DEC-033；Owner 2027-01-01：「加入一個《三國演義》類似咁嘅模式」 | UNVERIFIED |
| PG-REQ-373 | saga_tests REQ-373；saga.test.mjs | 可與敵將單挑，按神態選攻、守、詐；結義兄弟可助陣，可回馬 | DEC-033；Owner 2027-01-01：「加入一個《三國演義》類似咁嘅模式」 | UNVERIFIED |
| PG-REQ-374 | saga_tests REQ-374；saga.test.mjs（觸控由開場至勝出；離開後續戰） | 劇情按戰況推進，章節可由頭玩到分出勝負，並可續戰 | DEC-033；Owner 2027-01-01：「加入一個《三國演義》類似咁嘅模式」 | UNVERIFIED |
| PG-REQ-375 | saga_tests REQ-374-won；saga.test.mjs | 每章三項功績，跨次累積，記錄最快時間 | DEC-033；Owner 2027-01-01：「加入一個《三國演義》類似咁嘅模式」 | UNVERIFIED |
| PG-REQ-376 | saga_tests REQ-376；saga.test.mjs（CHAP=官渡） | 第二章官渡可由頭玩到分出勝負；可「詐稱袁軍」混過崗哨，出手即敗露；燒烏巢後張郃來投 | DEC-033；Owner 2027-01-01：「加入一個《三國演義》類似咁嘅模式」 | UNVERIFIED |
| PG-REQ-377 | saga.test.mjs 截圖（章節頁、對白、單挑） | 武將畫像具備大眾熟悉的三國人物特徵，全部自行製作；戰場上武將有姓氏將旗 | Owner 2027-01-01：「要用返其他三國遊戲類似既樣先似」 | UNVERIFIED |
| PG-REQ-378 | saga_tests REQ-378；saga.test.mjs 截圖 | 單挑時其他士兵退出圈外，不在兩將之間交戰 | DEC-033；Agent 按「自主決策」指示改善 | UNVERIFIED |
| PG-REQ-379 | saga_tests REQ-373；saga.test.mjs 截圖 | 武將騎馬上陣；兩將都騎馬時，單挑以策馬對衝、錯身交鋒進行 | Owner 2027-01-01：「要用返其他三國遊戲類似既樣先似」 | UNVERIFIED |
| PG-REQ-380 | saga_tests REQ-380；`CHAP=長坂坡 saga.test.mjs play` | 第三章「長坂坡」：沒有大寨採集，以趙雲單騎尋訪、救出甘夫人、抱阿斗突圍，再由張飛守橋喝退曹軍；有巡兵、高草藏身、青釭劍及三項功績；換人指揮時操作掣隨即轉到可指揮的武將 | DEC-033；Agent 按「自主決策」指示開發 | UNVERIFIED |
| PG-REQ-381 | saga_tests REQ-381 | 隊伍直線行進前逐格檢查路面，不會在樹林或石位轉角兜圈；自創戰營同用 | 同上 | UNVERIFIED |
| PG-REQ-382 | saga_tests REQ-382；saga.test.mjs | 演義戰役每到新目標自動記錄；落敗後可由該幕再戰，武將回復至最少七成半體力 | 同上 | UNVERIFIED |
| PG-REQ-383 | `tools/pipeline/saga_music.py`；響度、頻譜、起伏量度 | 標題、行軍、交戰各有一首自創配樂：古箏、胡琴、竹笛、大鼓配弦樂及銅管，五聲音階，有留白及起伏；戰場平靜與交戰時自動換曲 | Owner 2027-01-02：參考遊戲的音樂較好；聲音量度，Agent 聽不到，未有人聽過 | UNVERIFIED |
| PG-REQ-384 | `tools/pipeline/saga_music.py drums,hooves,flags`；響度量度 | 自創戰營及演義戰役的戰場聲分層：交戰人多時有後陣大鼓，騎兵奔馳有馬蹄聲，平靜時營寨有旗幡聲；各層按畫面所見加減 | Owner 2027-01-02 的參考；Agent 聽不到，未有人聽過 | UNVERIFIED |
| PG-REQ-385 | saga.test.mjs 截圖對照 | 大地圖遠處有薄霧，近處清楚，遠近分明 | 同上 | UNVERIFIED |
| PG-REQ-386 | saga_tests `REQ-386-*`；saga.test.mjs `CHAP=赤壁` | 第四章「赤壁」：霧中借箭、守七星壇候風、火船燒連環船、登岸敗曹操，一氣呵成；每幕可重戰及續玩；勝利有三項功績 | DEC-033；《三國演義》第四十六至五十回；未在 iPhone 試玩 | UNVERIFIED |
| PG-REQ-387 | saga_tests `REQ-387-*` | 船隻可點選及指揮，只行水路；草船兩側分開受箭，一側過重會傾側入水，須調轉船身；火船點火後沿連環船蔓延 | 同上 | UNVERIFIED |
| PG-REQ-388 | saga.test.mjs 截圖（951×587、466×678） | 大霧、夜色、箭雨、船身着火及火光映照均在戰場即時呈現；小地圖顯示船隻 | 同上 | UNVERIFIED |
| PG-REQ-389 | saga_tests `REQ-389-*`；saga.test.mjs | 劇情須敗走的武將不會被一擊打死而令關卡無法完結；揀兵後仍可「看目標」，掃蕩時目標跟住最近的敵軍 | 2027-01-02 試玩發現 | UNVERIFIED |
| PG-REQ-390 | saga_tests `REQ-390-*`；saga.test.mjs `CHAP=定軍山` 截圖 | 大地圖有真正的山：只可由山路上落，其餘是峭壁；上山較慢，居高者傷害較高、受傷較少；士兵、光圈、特效及點選都跟隨高度 | Owner 2026-12-30「唔好只有平地」；DEC-033；未在 iPhone 試玩 | UNVERIFIED |
| PG-REQ-391 | saga_tests `REQ-391-*`；saga.test.mjs `CHAP=定軍山` | 第五章「定軍山」：擒夏侯尚、夜奪對山、按兵待紅旗、馳下斬夏侯淵、敗張郃並登山奪寨；三項功績 | DEC-033；《三國演義》第七十、七十一回；未在 iPhone 試玩 | UNVERIFIED |
| PG-REQ-392 | saga_tests `REQ-391-*` | 敗走的敵將不再還手，被圍困過久會離場，不會成為打不死的敵人 | 2027-01-02 無畫面試玩發現 | UNVERIFIED |
| PG-REQ-393 | camp_tests `REQ-393-*`；free.test.mjs `hill` | 自創戰營可選「平原」或「丘陵」：丘陵中央有高地，每方各有一條上山路，大地圖在相鄰兩方之間另有小山；起點必在平地，建築只可建在平整地面；存檔保留地形，舊存檔照舊是平原 | DEC-033；Owner 2026-12-30「唔好只有平地」；未在 iPhone 試玩 | UNVERIFIED |
| PG-REQ-394 | saga_tests `REQ-394-*`；saga.test.mjs `CHAP=夷陵` 截圖 | 演義戰役的營房以軍營帳篷呈現；草地火勢會燒着相鄰帳篷，東南風下火焰更高，夜空映成火色 | DEC-033；未在 iPhone 試玩 | UNVERIFIED |
| PG-REQ-395 | saga_tests `REQ-395-*` | 八陣圖：陸遜離開黃承彥過遠會被飛沙走石所傷，緊隨則毫髮無傷；引路人只在陸遜跟上後才前行 | DEC-033；未在 iPhone 試玩 | UNVERIFIED |
| PG-REQ-396 | saga_tests `REQ-396-*`；saga.test.mjs `CHAP=夷陵` | 第六章「夷陵」：據山堅守、火燒八營、圍馬鞍山、遇趙雲收兵、出八陣圖；三項功績 | DEC-033；《三國演義》第八十三、八十四回；未在 iPhone 試玩 | UNVERIFIED |
| PG-REQ-397 | camp_tests REQ-397；free.test.mjs lord | 自創戰營第二時代起，主城可請本陣營三位名將其一，帶隊出戰、用絕技、可單挑；倒下一分鐘後歸隊；對手亦會請將；離開後接續不失；舊存檔照常可玩 | Owner 2027-01-01「唔同特嘅特別城堡兵」、THREE-KINGDOMS 階段 C | UNVERIFIED |
| PG-REQ-398 | camp_tests REQ-398 | 貨棧貼近主城時，商隊收入仍按路程計，不會無中生有 | 內部發現的錯誤（v1.96.0 及之前） | UNVERIFIED |
| PG-REQ-399 | grand_tests REQ-399；grand.test.mjs | 逐鹿天下：十六城、四方勢力、每季用兵一次；失都即瓦解；四位主公都可以一統；長期休養會失城 | GRAND-MAP.md | UNVERIFIED |
| PG-REQ-400 | grand_tests REQ-400；grand.test.mjs | 十六城攻守都有固定戰場而且可以打；守城撐滿七分鐘即勝 | GRAND-MAP.md | UNVERIFIED |
| PG-REQ-401 | grand.test.mjs REQ-401 | 戰鬥中途離開可接續，戰果及形勢重開網頁後仍在 | GRAND-MAP.md | UNVERIFIED |
| PG-REQ-402 | grand_tests REQ-402；free.test.mjs CITY=late | 最後一個對手的都城為四軍決戰，各有盟友 | GRAND-MAP.md | UNVERIFIED |
| PG-REQ-403 | camp_tests REQ-403；free.test.mjs war | 自創戰營可選戰爭迷霧：視野外的敵軍及未發現的建築不顯示、不能點選；已探索範圍隨存檔保留 | FREE-CAMP.md | UNVERIFIED |
| PG-REQ-404 | camp_tests REQ-404；free.test.mjs war | 自創戰營升時代所選的地標在地圖上落成；屹立時才有長期加成，被攻陷即失去，可重建；隨存檔保留 | FREE-CAMP.md | UNVERIFIED |
| PG-REQ-405 | camp_tests REQ-405；free.test.mjs war（PICK=大河；CITY=jiangling） | 自創戰營可選「大河」：河道分隔各方，所有起點可經橋互通，兩方時必須過橋；橋上不可起建築 | FREE-CAMP.md | UNVERIFIED |
| PG-REQ-406 | app_tests（road 頁）；瀏覽器四種尺寸 | 主頁只有一個「遠征」入口，內有出征、征途、今日征途、死守及軍營；舊存檔的城池、黃金及未完的一程不受影響 | MARCH.md | UNVERIFIED |
| PG-REQ-407 | march_tests：REQ-407 | 遠征：帶入場的每隊人數、階級、主將傷勢及寶物照上一站；中途離開可接續 | MARCH.md | UNVERIFIED |
| PG-REQ-408 | march_tests：REQ-408；瀏覽器 | 六種任務（守隘、破寨、劫糧、救援、突圍、斬將）及決戰，各有固定開放地圖，目標一直在畫面上 | MARCH.md | UNVERIFIED |
| PG-REQ-409 | march_tests：REQ-409 | 戰後結算：陣亡者不回來，全隊陣亡即失去該隊，生還者得歷練升階，主將只會受傷 | MARCH.md | UNVERIFIED |
| PG-REQ-410 | march_tests：REQ-410；march.test.mjs | 八站路線，每站二至三條岔路；出戰前看到地形、任務、強度及戰利品 | MARCH.md | UNVERIFIED |
| PG-REQ-411 | march_tests：REQ-411；march.test.mjs | 勝後三選一：補兵、新隊伍或寶物 | MARCH.md | UNVERIFIED |
| PG-REQ-412 | march.test.mjs | 關閉網頁後回到同一處；走得越遠開放越多主將，走完開放更高階 | MARCH.md | UNVERIFIED |
| PG-REQ-413 | app_tests；march.test.mjs | 主頁「遠征」直接進入新模式；十八城、征途、今日征途、死守及軍營收入「舊戰役」，存檔不變；六種任務各有兩張地圖 | MARCH.md | UNVERIFIED |
| PG-REQ-414 | march_tests：REQ-414 | 功勳及每日軍令計入新遠征、自創戰營、逐鹿天下及演義戰役；已領取的不會再發 | MARCH.md | UNVERIFIED |
| PG-REQ-415 | march_tests：REQ-415 | 出發前可用金幣添置軍備（槍兵、草藥、老兵）；金幣不足不可買，已付的才會得到 | MARCH.md | UNVERIFIED |
| PG-REQ-416 | 瀏覽器觸控一局（951×587）；模擬六局 | 決戰有盟軍兩隊助攻；軍勢健全者以直接打法可勝，損兵過半者難勝 | MARCH.md | UNVERIFIED |
| PG-REQ-417 | march_tests：REQ-417；瀏覽器四種尺寸畫面 | 封面、首頁、App 圖示重做：同一幅黃昏關城，不出現人像；首頁只留一個主掣、五個純文字模式掣及一行小掣 | Owner 2027-01-02：「首頁 封面 音樂音效都要全面升級」「好花」「唔好出人樣」 | UNVERIFIED |
| PG-REQ-418 | march_tests：REQ-418 | 武將高矮照《三國演義》原文：關羽、華雄九尺；趙雲、張飛、許褚、諸葛亮、陸遜八尺；劉備七尺五寸；曹操七尺。呂布原文只說「長大」，定為九尺二寸，全場最高（設計決定）；其餘無記載者作八尺。騎馬時連馬縮放，故只取身高差的一半，免得馬匹大小失真；以同比例並排圖核對眼睛高度 | Owner 2027-01-02：「身型高度要核對下」 | UNVERIFIED |
| PG-REQ-419 | march_tests：REQ-419；`tools/pipeline/score.py check` 音準量度；響度、頻譜、靜止段量度 | 六首配樂全部重錄：主奏的箏、胡琴（獨奏小提琴奏成）、笛改用真錄音，不再用程式合成；同一主題貫穿標題、行軍、交戰、守城、攻城及首領，首領及攻城另有第二主題 | Owner 2027-01-02：「首頁 封面 音樂音效都要全面升級」 | UNVERIFIED |
| PG-REQ-420 | march_tests：REQ-420；長度及響度量度 | 介面及標誌音效全部重做，與配樂同調：按鈕、翻頁、拿起、放下、拒絕、得牌、金錢、倒數、合成、附魔、治療、號角、戰鼓、開戰、勝、負；重擊、城門、爆炸加厚，雷聲重做 | 同上 | UNVERIFIED |
| PG-REQ-421 | march_tests：REQ-421；瀏覽器畫面 | 遠征第六階段：主將增至八位（許褚重步兵、陸遜弓兵及鼓舞）；寶物增至十六件，新增六件，其中軍令狀、重鎧有得有失 | DEC-034；Owner：「擴展遊戲」 | UNVERIFIED |
| PG-REQ-422 | march_tests：REQ-407 至 409 逐站；瀏覽器觸控 | 遠征六種任務各增第三張地圖：三岔口、水寨、石橋道、斷谷、密林、草谷；每站有兩條以上打法，敵將被擊倒必定完場 | DEC-034；Owner：「擴展遊戲」 | UNVERIFIED |
| PG-REQ-423 | app_tests：REQ-423；靜音錄取左右聲道量度 | 戰鬥聲按畫面位置分左右，按鏡頭所望之處分遠近；大地圖任何位置的戰鬥都同樣清楚，不再以主城為準；直屏開場不以對話框遮住己方隊伍 | Owner：「音樂音效都要全面升級」 | UNVERIFIED |
| PG-REQ-424 | camp_tests REQ-424；free.test.mjs post | 自創戰營有中立要地：相鄰各方之間各一座糧場（持續送來三項資源），中央一座烽火台（同一方全軍攻擊加一成）。士兵企進圈內即升旗佔領，雙方同在則停住，可被奪去；要地有視野、不可在其上建築、隨存檔保留；電腦對手亦會爭奪；舊存檔不受影響 | FREE-CAMP.md；DEC-031 | UNVERIFIED |
| PG-REQ-425 | grand_tests REQ-425、REQ-400；free.test.mjs post（CITY） | 逐鹿天下每座城的戰場都有要地：糧場以該城物產為主；有主之城由守軍先據烽火台，我方守城則在我方手中，無主之城無人佔據；出征前在城池頁說明；進行中的舊戰鬥不受影響 | GRAND-MAP.md | UNVERIFIED |
| PG-REQ-426 | clock_tests；四種摺機姿勢截圖 | iPhone Duo 外屏打直：所有選單頁避開右側時鐘，但只避真正同一高度的部分；首頁標題、城樓及按鈕同一中線，按鈕由左至右用盡闊度，畫面底部沒有硬邊。打橫時英文名不壓住屋頂，按鈕放大。大地圖各模式的暫停及速度掣放在時鐘上方，對白框不被時鐘遮住 | Owner 2027-01-02 截圖：「仲係有d怪」「排位」 | UNVERIFIED |
| PG-REQ-427 | camp_tests REQ-427；free.test.mjs reign | 自創戰營第二種勝法：同一方（連盟友）佔齊全部要地並守住三分鐘即勝，對手佔齊則我方敗；易手即歸零，爭奪中停住；雙方都有警告及倒數，倒數期間公開要地歸屬；電腦會全軍奪回，新手級不會主動佔齊；進度隨存檔保留；逐鹿天下、演義及舊存檔不適用 | FREE-CAMP.md | UNVERIFIED |
| PG-REQ-428 | camp_tests REQ-428 | 大地圖行軍時，落單的士兵自行繞路歸隊，全隊不會為一人來回兜圈而永遠到不了目的地 | FREE-CAMP.md | UNVERIFIED |
| PG-REQ-429 | camp_tests REQ-429；saga_tests REQ-396 | 玩家命令交戰中的隊伍走向遠離敵人的方向（包括「回城」），隊伍先脫身再走，最多六秒不還手，途中照樣受傷；向敵人方向行軍仍會接戰；電腦不變。夷陵上馬鞍山時多兩隊援兵 | FREE-CAMP.md | UNVERIFIED |
| PG-REQ-430 | march_tests REQ-430 | 自創戰營戰績：設定頁每個陣營以三粒菱形標示曾擊敗新手、均勢、強敵（不論幾方），舊存檔的勝仗照計；結算頁標明首勝或新紀錄 | FREE-CAMP.md | UNVERIFIED |
| PG-REQ-431 | saga_tests REQ-380；電腦代打兩種打法各六次；saga.test.mjs（長坂坡） | 長坂坡抱阿斗突圍有壓力但不靠運氣：得阿斗後 11 秒及 34 秒各有一波包抄；橋口不設堵截，去到橋前約六步張飛即接應並回一口氣。代打十二次全勝，突圍段最低血量 47–87% | FREE-CAMP.md | UNVERIFIED |
| PG-REQ-432 | tests/saga_play.gd（電腦代打，人手執行） | 虎牢、官渡不再行過場：呂布來襲兵力增加；破呂布後、攻關樓時、土山後、烏巢起火後及攻袁紹大寨時各有反撲；關樓及大寨耐久提高；限時獎章由 18／20 分鐘改為 12／13 分鐘。每十秒才下一次訓練令的慢手代打仍六次全勝；赤壁代打六次全勝，不作改動 | FREE-CAMP.md | UNVERIFIED |
| PG-REQ-434 | grand_tests REQ-434；grand.test.mjs | 逐鹿天下季策：一季可不出兵而施一策——屯田、募兵（下一戰生效，各最多兩次）、離間（相鄰敵城弱一級）、休兵（一方四季不來犯，同時只可一約，我方先攻即毀）、築城（守該城多兩座箭塔，失城即失）；施策後各方照常行動；退敵前不可施策；舊存檔可繼續 | GRAND-MAP.md | UNVERIFIED |
| PG-REQ-435 | grand_tests REQ-435 | 逐鹿天下敵方季策：第三季起，當季不用兵的勢力會加固一座與我方相接的城（多兩座箭塔、一隊盾兵），每方同時一座，大地圖戰報及城池頁說明；離間可破；與我休兵者不加固；易主即失 | GRAND-MAP.md | UNVERIFIED |
| PG-REQ-343 | realm_tests REQ-343 | 較高級敵將的採集地被劫時，抽調最近的一至兩隊回防，賊去後歸隊；頭兩章除外；玩家可藉此引開其前線兵力 | Owner：「戰場空間感要大先有戰術」 | UNVERIFIED |
| PG-REQ-342 | realm_tests REQ-342 | 劫糧：兩名以上士兵佔住對方採集地而附近沒有對方士兵時，每秒搬走對方 3 份該類物資；雙方同規則；第一關除外 | Owner：「繼續開發新玩法」 | UNVERIFIED |
| PG-REQ-341 | arena_tests REQ-193；五種螢幕形狀影圖 | 爭霸玩法頁分四頁（戰局、戰場、兵種、地標），每頁最多八行大字；戰後頁橫向時分兩欄 | Owner：「所有模式、所有畫面、所有位置都唔好遮住，亦都唔好浪費空間」 | UNVERIFIED |
| PG-REQ-340 | realm_tests REQ-340 | 拒馬：拖村民到空地，用 40 木起一排尖樁（每方最多三排）；衝鋒中的敵騎兵被擋停並受傷，敵方步兵通過時減速，經過會磨損直至倒塌；己方不受影響；較高級敵將亦會起 | Owner：「繼續開發新玩法」 | UNVERIFIED |
| PG-REQ-339 | realm_tests REQ-339 | 較高級敵將會攔截軍令：由第二次「奪下據點」軍令起，派一隊兵到該據點，並有提示；被攔截的軍令完成後賞賜加半 | Owner：「繼續開發新玩法」 | UNVERIFIED |
| PG-REQ-338 | realm_tests REQ-338；截圖 | 爭霸「軍令」：開戰約一分鐘後，每場最多四次，限時 80 秒，奪指定據點、擊潰標示部隊或擊倒四名敵方村民，完成得物資，過期無罰；地面及小地圖有金圈，小地圖下顯示目標及倒數；第一關沒有 | Owner：「繼續開發新玩法」 | UNVERIFIED |
| PG-REQ-337 | tale_tests REQ-337；截圖 | 左右戰局的提示（親衛、反撲）顯示期間，不被一般訊息蓋過；親衛護主期間，頂部目標欄改寫「先破親衛，再斬敵將」 | 瀏覽器試玩發現提示被火勢訊息蓋過 | UNVERIFIED |
| PG-REQ-336 | tale_tests REQ-336；tale_war | 將星傳單挑戰役的最後一位敵將重傷時，兩隊親衛現身護主；親衛未破前（最多 50 秒）他只受一成半傷害，有光環、號角及文字提示；親衛破後可斬將。起因：瀏覽器試玩發現單挑戰役 1:40 即勝 | Owner：自主決策產品化 | UNVERIFIED |
| PG-REQ-335 | tale_tests REQ-335；tale_war | 將星傳守據點戰役（借箭過江、四座烽台、一條江）：佔夠據點開始倒數後，敵軍定時派隊反撲離主將最遠的據點，次數有限（3 至 5 次）並顯示第幾次，有號角、文字及小地圖提示；倒數改為 30 至 35 秒。起因：瀏覽器試玩發現借箭過江 52 秒即勝 | Owner：自主決策產品化 | UNVERIFIED |
| PG-REQ-334 | realm_tests REQ-334；realm_whole | 第一章第一關的敵將在 8:00 前只爭據點，不攻我方主城，並且最多同時訓練至 5 隊兵，讓新玩家學習；其他關不變 | Owner：自主決策產品化 | UNVERIFIED |
| PG-REQ-333 | realm_tests REQ-333 | 全殲一隊精銳者奪其軍旗，得 60 金，雙方相同並有宣告；較高級敵將會把體力低於四成半的老兵撤回主城休整（每次一隊），並提示玩家可追擊；存檔可接續 | Owner：「繼續開發新玩法」 | UNVERIFIED |
| PG-REQ-332 | realm_tests REQ-332；截圖 | 精銳部隊揹軍旗行軍（雙方按陣營顏色，全場最多十面）；戰後頁列出我方戰功最高的一隊；功績「練成 10 隊精銳」賞金 500 | Owner：畫面及玩法持續提升 | UNVERIFIED |
| PG-REQ-331 | realm_tests REQ-331；瀏覽器觸控 | 爭霸「老兵」：部隊擊倒 4 人升老兵、10 人升精銳（重兵種及主將作 3 人計，村民不計），攻加 12%／25%，受傷減 8%／16%，徽號上有金色臂章；拖回主城而四周無敵軍時，每秒回復 5% 體力，每 5 秒以半價補回一人，等級保留；雙方相同，存檔可接續 | Owner：「繼續開發新玩法」 | UNVERIFIED |
| PG-REQ-330 | 截圖（五種屏幕）；mend.test | 主城受損看得見：跌至 92% 以下牆腳開始有石塊，傷得愈重愈多，修好逐步清走；有村民修城時牆邊搭起木棚架，敲打有木屑、塵及聲音，修畢有光環 | Owner：美術及特效 60/100 | UNVERIFIED |
| PG-REQ-329 | tale_tests REQ-251（七地圖）、REQ-329；瀏覽器觸控 | 將星傳 28 關中 13 關改用「開闊山谷」「大江兩岸」「雪嶺冰門」「濕地」，由三張地圖增至七張；未打完的舊戰局留在原地圖打完 | Owner：「Dota 應該係要開放地圖」「太細太單調」 | UNVERIFIED |
| PG-REQ-328 | realm_tests REQ-328；瀏覽器觸控；五尺寸截圖 | 爭霸「傭兵營」：開放地圖每圖四處營帳（左右對稱，兵種相同），75 秒起有一隊待募；一方守住 5 秒而無敵軍即加入，人口滿則不可；之後 120 秒再開；5 分鐘後可出盾兵；第一關不開；電腦對手會派一隊去 | Owner：「戰場空間感要大先有戰術」「爭霸可以擴展」 | UNVERIFIED |
| PG-REQ-327 | realm_tests REQ-327；瀏覽器觸控；五尺寸截圖 | 爭霸「修城」：把村民拖到己方主城，每人每秒補 5 點、每 10 點用 1 木，最多兩隊；主城受擊後 4 秒內停工；決戰後效率隨倍數下降；修好或木盡自動返工；電腦對手城牆低於七成亦會修 | Owner：「爭霸可以擴展」 | UNVERIFIED |
| PG-REQ-326 | realm_tests REQ-326；瀏覽器觸控；五尺寸截圖 | 爭霸「決戰」：第八分鐘起雙方城牆受創每分鐘加一倍半（十分鐘四倍、十二分鐘七倍），城箭同時漸疏（最多三分一），宣告一次，狀態列顯示倍數，電腦轉為主動攻城；將星傳不受影響 | 自測：F4 六局全部拖到十二分鐘時限 | UNVERIFIED |
| PG-REQ-325 | realm_tests REQ-323-across（七地圖、槍騎兵及輕兵逐人到達）、REQ-323-no-nook（每圖約 150 個起點） | 開放地圖上，任何士兵由任何可站立位置出發，都不可在崖邊凹位原地卡死；直線檢查逐格，起步格必須真正可達 | 自測發現：山谷主城斜路旁有騎兵永久卡住 | UNVERIFIED |
| PG-REQ-324 | realm_tests REQ-243、REQ-323（gate）；瀏覽器觸控；五尺寸截圖 | 爭霸第三章五關、帝業及霸業的雪地場次改用新開放地圖「雪嶺冰門」（38×38，雙方門前各一道雪嶺，中央冰門，兩側遠路，嶺間商隊走廊，四據點）；七章至此全部為開放地圖；舊地圖保留給未打完的戰局 | Owner：「地圖可以拉大」「唔好只有平地」「原本個個長方型，太細太單調」 | UNVERIFIED |
| PG-REQ-323 | realm_tests REQ-243、REQ-291、REQ-323；瀏覽器觸控；五尺寸截圖 | 爭霸第二章五關、帝業第一場及霸業兩場改用新開放地圖「大江兩岸」（38×38，彎曲大江可涉水而行較慢，兩岸各有山頭，四據點，十二叢草）；霸業另兩場改用「開闊山谷」；舊地圖保留給未打完的戰局 | Owner：「地圖可以拉大」「唔好只有平地」「原本個個長方型，太細太單調」 | UNVERIFIED |
| PG-REQ-322 | realm_tests REQ-322；瀏覽器觸控；五尺寸截圖 | 爭霸第一章「山谷烽煙」五關改用新的開放地圖「開闊山谷」（38×38，兩條山脊俯瞰中路，兩側遠路，三據點，十二叢草），帝業第三場同改；開放地圖可設車路：商隊沿路橫過戰場，被奪後沿中路返主城，小地圖顯示車的位置；舊地圖保留，未打完的舊戰局仍可接續 | Owner：「地圖可以拉大」「唔好只有平地」「原本個個長方型，太細太單調」 | UNVERIFIED |
| PG-REQ-321 | realm_tests REQ-321；news.test.mjs；五尺寸截圖 | 爭霸「軍情」：第一關以外，每場最多三次有使者到，雙方收到同一消息，16 秒內可在兩個決定中選一，各有代價（資源、兵員、主城、體力）；不選即放棄；內容及時間由該場種子決定，存檔可接續；較低級敵將隔次才理會 | Agent（Owner 授權自主設計） | UNVERIFIED |
| PG-REQ-320 | tale_tests REQ-320；flag.test.mjs；五尺寸截圖 | 將星傳新章「奪旗」四回：主將站在敵旗旁拔旗，揹旗行慢，帶回主城才算一面；倒下則旗落地，敵人可扶回；敵騎亦會來偷我旗，我方踏過即歸位；失旗達上限即敗；三將同場可由同伴拿旗；存檔可接續 | Agent（Owner 授權自主設計） | UNVERIFIED |
| PG-REQ-319 | tale_tests REQ-319；戰後頁五尺寸截圖 | 將星傳戰後頁逐位主將列出等級、出招次數、倒下次數及最常倒在甚麼之下；倒下兩次以上而落敗，提示按該原因給出；舊存檔可接續 | Agent（Owner 授權自主設計） | UNVERIFIED |
| PG-REQ-318 | seven.mjs lords 截圖 | 將星傳三名敵將遠看可分：腳下範圍圈、身上光色及血條旁徽號各按火、霜、雷；血條仍為紅色以示敵方 | Agent（Owner 授權自主設計） | UNVERIFIED |
| PG-REQ-317 | sky.test.mjs 截圖及影格 | 風雨有重量：雨點落地濺起小圈（水面較大），馬及巨人在濕地踢起泥水，大風時火舌斜向下風、煙和火星被吹走；開放地圖的積水只留在泥路上（v1.42.0 起誤畫在河面、草地及樹叢）；只改畫面，不影響戰鬥結果 | Agent（Owner 授權自主設計） | UNVERIFIED |
| PG-REQ-316 | realm_tests REQ-316；五尺寸截圖 | 爭霸戰後「戰局圖」：每 5 秒記錄雙方兵力，畫出消長、升級、軍備及變天時刻，標出折兵最多的一仗並以一句說明；沒有明顯轉捩點便不說；舊存檔可接續 | Agent（Owner 授權自主設計） | UNVERIFIED |
| PG-REQ-315 | tale_tests REQ-315 | 將星傳「總攻」：難度 3 以上而目標是破城、堅守、佔點或擊將的回合，敵軍於 125 秒起每 100 秒發動一次總攻，4、6 或 8 隊循同一路壓境；10 秒前擂鼓預告；舊存檔可接續 | Agent：電腦代打 36 局全勝、主將只倒下一次，後段過易 | UNVERIFIED |
| PG-REQ-314 | tale_tests REQ-314；四尺寸截圖 | 將星傳「將與天時」：霍川、顧滄擅雨，蘇弦擅風，岳崢擅霧；敵將屠烈擅風、寒翎擅霧、雷煞擅雨。在其天色之下我方技能冷卻減三成，敵將出招快三成；變天時說明對誰有利，頭像外圈發光 | Agent（Owner 授權自主設計） | UNVERIFIED |
| PG-REQ-313 | realm_tests REQ-313 | 爭霸到時限時，以據點比例加主城剩餘體力比例合計判勝負（原本只比據點數，主城近乎全滿亦會因少一個據點而輸） | Agent（Owner 2026-12-31 要求提出「天關」調整建議） | UNVERIFIED |
| PG-REQ-312 | realm_tests REQ-312 | 敵將利用天氣（普通難度以上）：大霧時兵力相若便提早進攻並有警告；大風時點燃我軍旁邊的草叢，但不燒自己人；將下雨時提早用天火。雨中天火落空（沒有傷到人）只需等 12 秒便可再用，雙方相同 | Agent（Owner 授權自主設計） | UNVERIFIED |
| PG-REQ-311 | realm_tests REQ-311；`tests/web/sky.test.mjs`；四尺寸截圖 | 「變天」：爭霸及將星傳每場中途隨機轉天色，次序及時間由該場種子決定，存檔接續一致；開戰 75–130 秒後首次，維持 45–65 秒，事前 12 秒預告並顯示餘下時間。大雨熄滅草火且不能點火；大霧令雙方弓手射程減三成；大風令草火蔓延更遠；原本下雨的關卡可暫時雨停。雪地不下雨；以草火取勝的關卡不下雨；V1、L3、H1 天色固定 | Owner 2026-12-31：加入隨機天氣系統 | UNVERIFIED |
| PG-REQ-310 | tale_tests REQ-310；四尺寸截圖 | 將星傳「戰場靈泉」：開戰 70 秒起，戰場中線兩側輪流湧出靈泉（疾風、烈焰、回春），留 40 秒；雙方主將先到先得，加成全軍；光柱、小地圖及剩餘時間可見；敵將會前來爭奪；舊存檔可接續 | Owner：玩法要再增加；戰場空間感要大先有戰術 | UNVERIFIED |
| PG-REQ-114 | Owner 評審 | GAMEPLAY-EXPANSION（DEC-019／020）：畫面重做 | 進行中 | NOT TESTED |

UNVERIFIED 表示已在 Mac 或模擬環境測試通過，但未在驗收環境（iPhone Safari／PWA）驗收。M0 證據位置見 [M0-WEB 報告](../reports/M0-WEB-REPORT.md)，其後各版見 [state/current.md](../../state/current.md)。

未獲批准的提案見 SDD v1.1 第 3 節（`PG-ASM`）。
