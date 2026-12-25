# 素材生成流程

角色、裝備、動作及場景均由程式生成，毋須人手在 Blender 操作。流程使用絕對路徑 `/Volumes/Ext/GameProjects/PassGuard`。

## 前提
- Blender 5.2.6：`tools/blender/Blender.app`（由官方 DMG 逐檔複製，見 EVD-035）。
- Godot 4.7.2：`tools/godot/Godot.app`。
- 原始素材在 `source-assets/`，雜湊須符合 `SOURCE-HASHES.txt`。

## 步驟
在 `repo/` 執行：

```zsh
W=/tmp/passguard-assets
tools/pipeline/try.sh $W archer guard light axe giant lancer          # 網格、三級 LOD、貼圖、動作
/Volumes/Ext/GameProjects/PassGuard/tools/blender/Blender.app/Contents/MacOS/Blender -b --factory-startup \
  --python tools/pipeline/env.py -- $W/env                            # 樹、石、城牆、樹葉貼圖
UNITS=$W/out/ tools/check_anim.sh                                      # 動作檢查
cp $W/out/*_{anim,lod0.mesh,lod1.mesh,lod2.mesh}.* $W/out/*_{albedo,normal,orm}.png game/assets/units/
/Volumes/Ext/GameProjects/PassGuard/tools/godot/Godot.app/Contents/MacOS/Godot --headless --path game --import
```

只改動作時，前面加 `ANIM_ONLY=1`，會略過貼圖烘焙。`DRAFT=1` 只作預覽，不可用於交付。

## 程式
| 檔案 | 內容 |
|---|---|
| `rig.py` | 20 節骨架、姿勢計算、步行 |
| `clips.py` | 全部人形動作 |
| `kit.py` | 裝備建模、貼圖烘焙、減面、匯出 |
| `units.py` | 五款人形兵種 |
| `horse.py` | 戰馬、騎手及騎槍 |
| `env.py` | 場景 |
