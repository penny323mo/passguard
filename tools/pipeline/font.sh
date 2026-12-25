#!/bin/zsh
# font.sh : subset of Noto Sans TC (OFL) with every character used by the game text
R=${0:a:h}/../..; P=/Volumes/Ext/GameProjects/PassGuard; mkdir -p $R/game/assets/fonts
T=$(cat $R/game/**/*.gd $R/game/data/*.json | tr -d '\n')
$P/tools/py/bin/pyftsubset $P/source-assets/fonts/NotoSansTC-Bold.otf --text="$T　，。、：；！？（）「」0123456789%+-/." --output-file=$R/game/assets/fonts/ui.otf --layout-features='' && cp $P/source-assets/fonts/OFL.txt $R/game/assets/fonts/OFL.txt && ls -l $R/game/assets/fonts/ui.otf
