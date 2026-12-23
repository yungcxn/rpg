#!/bin/bash
# a.sh <out> <scale> <sets> <levels> [frames]: rebuild and view the sets, a row a set and level
cd /home/can/Documents/rpg/agent/scratch/bodies/armour_fj; python3 gen.py $(echo $3 | sed 's/./& /g'); cd ..; r=
for s in $(echo $3 | sed 's/./& /g'); do for l in $(echo $4 | sed 's/./& /g'); do python3 armour_fj/draw.py $s$l; [ "$r" ] && [ $l = ${4:0:1} ] && r="$r /"
for f in ${5:-0 4}; do r="$r armour_fj/${s}_down_$l:$f armour_fj/${s}_right_$l:$f"; done; done; done
python3 armour_fj/view.py $1 $2 $r; python3 align.py armour_fj $3
