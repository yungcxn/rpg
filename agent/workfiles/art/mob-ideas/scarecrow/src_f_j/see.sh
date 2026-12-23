#!/bin/sh
# see.sh <set> [frames] [scale]: draw a set and its sheet
cd "$(dirname "$0")/.." && python3 scarecrow_fj/draw.py $1 && python3 look.py scarecrow_fj $1 ${2:-0} ${3:-8}
