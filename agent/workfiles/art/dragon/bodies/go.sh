#!/bin/bash
# go.sh <set><level>.. : heads, strips, then finish.py; only faults are printed
cd ~/Documents/rpg/agent/scratch/bodies; python3 r5_dragon/heads.py
[ $# = 0 ] && set -- a1 a2 a3 b1 b2 b3 c1 c2 c3 d1 d2 d3 e1 e2 e3
./make.sh r5_dragon "$@" | grep -v "^ok" | sort -u -k2,9 | head -${N:-14}
python3 r5_dragon/finish.py
