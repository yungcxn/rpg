#!/bin/sh
# go.sh <sets> [frames] [scale]: tables -> strips -> r5_fighter/sheet.png
cd /home/can/Documents/rpg/agent/scratch/bodies
python3 r5_fighter/build.py $1 && python3 look.py r5_fighter ${4:-$1} ${2:-0} ${3:-8} && cp overview/r5_fighter.png r5_fighter/sheet.png
