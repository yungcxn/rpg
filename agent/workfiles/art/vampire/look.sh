#!/bin/bash
# look.sh [<regex>]: the poses of the rig into scratch/vampire-levels/l1.tri; then puppet.py draws every level on them
cd ~/Documents/rpg; S=agent/scratch/vampire-levels; mkdir -p $S
VLEVEL=1 VSHOTS="$1" KITS_VLOOK=count blender -b --factory-startup -P agent/workfiles/blender/export.py -- agent/workfiles/blender/vampire/game.py $S/l1.tri >$S/log1 2>&1
grep -h "Error" $S/log? | sort -u | grep -v cattrs | head -5
python3 agent/workfiles/art/vampire/puppet.py split
