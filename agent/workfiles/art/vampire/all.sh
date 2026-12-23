#!/bin/bash
# all.sh [levels]: every attack frame, a sheet a facing and level: scratch/vampire-levels/a_<facing>_<level>.png
cd ~/Documents/rpg; S=agent/scratch/vampire-levels
for f in down right up; do for l in ${1:-1 2 3}; do python3 agent/workfiles/art/vampire/puppet.py "vamp_(?!idle|walk|hurt|sig|hunch|change_flash).*_$f" $S/a_${f}_$l.png 3 $l 12 >/dev/null & done; done; wait
