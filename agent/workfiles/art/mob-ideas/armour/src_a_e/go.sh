#!/bin/sh
# go.sh <set> [frames] [scale]: build and look
cd "$(dirname "$0")" && python3 gen.py && cd .. && python3 parts.py armour_ae ${1}1 ${1}2 ${1}3 >/dev/null && python3 armour_ae/fill.py $1 && python3 align.py armour_ae $1 && python3 look.py armour_ae ${1} ${2:-0,4} ${3:-8}
