#!/bin/bash
# make.sh <artist> <set><level>...    e.g. make.sh fighter_one a1 a2 a3: export and draw both facings
#   -> agent/scratch/bodies/<artist>/<set>_<down|right>_<level>.png, 64x48 cells in one row, on grass
# make.sh <artist> sheet [scale=6] <name>...   those strips under each other, every frame: sheet.png
# the model: agent/workfiles/blender/bodies/<artist>.py, told SET and LV by the environment; its
# shots are idle_down and idle_right. raster options (a pasted head ..): <artist>/options.txt, a line
# "<set><level|*> <down|right> <options>"
cd ~/Documents/rpg; g=$1; shift; D=agent/scratch/bodies; O=$D/$g; mkdir -p $O
if [ "$1" = sheet ]; then shift; exec python3 $D/strip.py sheet $O "$@"; fi
# the px binary is this artist's own: another's half written scene never stops it
M=agent/tool/px/raster/Material/$g.zig
if [ ! -x $O/px ] || [ $M -nt $O/px ]; then
  for try in 1 2 3 4 5 6; do
    zig build px -Darsenal=$g --cache-dir $D/cache/$g -- help >/dev/null 2>$O/err.txt
    grep -qE "\.zig:[0-9]+:[0-9]+: error" $O/err.txt || { cp "$(ls -t $D/cache/$g/o/*/px | head -1)" $O/px; touch $O/px; break; }
    grep -qE "$g.zig:[0-9]+:[0-9]+: error" $O/err.txt && { grep -A6 "$g.zig.*error" $O/err.txt | head -30; exit 1; }
    sleep 15
  done
fi
[ -x $O/px ] || { echo "no px: $(grep error $O/err.txt | head -3)"; exit 1; }
one() {
  local set=${1:0:1} lv=${1:1} slot
  export SET=$set LV=$lv
  for slot in 1 2 3 4 5 6; do exec 9>$D/blender$slot.lock; flock -n 9 && break; [ $slot = 6 ] && flock 9; done
  timeout 200 blender -b --factory-startup -P agent/workfiles/blender/export.py -- \
    agent/workfiles/blender/bodies/$g.py $O/$1.tri >$O/$1.log 2>&1
  exec 9>&-
  grep -v cattrs $O/$1.log | grep -E "^(  File .*bodies|[A-Za-z]*Error|.*clash)" | tail -5
  for f in down right; do
    local more=$(grep -hE "^($1|$set\*) $f " $O/options.txt 2>/dev/null | head -1 | cut -d' ' -f3-)
    $O/px raster $O/$1.tri idle_$f $more >$O/$1_$f.txt 2>$O/$1_$f.err || { head -3 $O/$1_$f.err; continue; }
    $O/px view $O/$1_$f.txt $O/raw_$1_$f.png 1 >/dev/null 2>&1
    python3 $D/strip.py strip $O/raw_$1_$f.png $O/${set}_${f}_$lv.png && echo "ok ${set}_${f}_$lv" && rm -f $O/raw_$1_$f.png $O/$1_$f.err
  done
}
for k in "$@"; do one $k & done; wait
