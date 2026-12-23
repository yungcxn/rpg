#!/bin/bash
# go.sh <sets> [frame]: carve, lay out, clean, look (s1.png)
cd ~/Documents/rpg/agent/scratch/bodies; python3 r5_gargoyle/sets.py $1 || exit 1
for s in $(echo $1 | grep -o .); do python3 parts.py r5_gargoyle ${s}1 ${s}2 ${s}3 | grep -v ^ok; done
python3 r5_gargoyle/clean.py $(echo $1 | grep -o .)
python3 r5_gargoyle/see.py ${3:-s1} ${4:-6} ${2:-0} $(echo $1 | grep -o . | sed 's/^/r5_gargoyle:/')
