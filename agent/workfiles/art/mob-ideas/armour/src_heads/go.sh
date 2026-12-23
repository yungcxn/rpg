#!/bin/sh
# go.sh <sets> [frames] [scale]: build, check, look
cd "$(dirname "$0")" && python3 gen.py && cd .. && python3 parts.py r5_armour $(for s in $(echo $1 | grep -o .); do echo ${s}1 ${s}2 ${s}3; done) >/dev/null && for s in $(echo $1 | grep -o .); do python3 r5_armour/fill.py $s; done; python3 align.py r5_armour $1; python3 levels.py r5_armour $1; python3 look.py r5_armour $1 ${2:-0,4} ${3:-8}
