#!/bin/zsh
setopt extendedglob # relief.json holds no words, only numbers
# font.sh : subsets of Noto Sans TC (interface) and Noto Serif TC Black (titles), both OFL, with every character used by the game text
set -e; R=${0:a:h}/../..; P=/Volumes/Ext/GameProjects/PassGuard; mkdir -p $R/game/assets/fonts; F=$P/source-assets/fonts; PB=$P/tools/py/bin
X=$(mktemp); { cat $R/game/**/*.gd $R/game/data/^relief.json; print -r -- '　，。、：；！？（）「」×0123456789%+-/.' } | python3 -c 'import sys; print("".join(sorted(set(sys.stdin.buffer.read().decode("utf-8")) - {"\n", "\t", "\r"})), end="")' > $X # each sign once: the whole text has outgrown a command line
[[ -f $F/NotoSerifTC-Black.ttf ]] || $PB/fonttools varLib.instancer $F/NotoSerifTC-VF.ttf wght=900 -o $F/NotoSerifTC-Black.ttf
$PB/pyftsubset $F/NotoSansTC-Bold.otf --text-file=$X --output-file=$R/game/assets/fonts/ui.otf --layout-features=''
$PB/pyftsubset $F/NotoSerifTC-Black.ttf --text-file=$X --output-file=$R/game/assets/fonts/title.ttf --layout-features=''
cp $F/OFL.txt $R/game/assets/fonts/OFL.txt; ls -l $R/game/assets/fonts/*.?tf
