#!/bin/bash
# go.sh <sets> [frames] [scale]: gen, draw, sheet
cd /home/can/Documents/rpg/agent/scratch/bodies/armour_fj && python3 gen.py $(echo $1 | sed 's/./& /g') && cd .. || exit 1
for s in $(echo $1 | sed 's/./& /g'); do python3 armour_fj/draw.py ${s}1 ${s}2 ${s}3; done
python3 look.py armour_fj $1 ${2:-0,4} ${3:-8}; python3 align.py armour_fj $1
