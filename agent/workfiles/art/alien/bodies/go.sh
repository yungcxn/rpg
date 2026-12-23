# go.sh <sets> [scale]: txt -> parts -> strips -> look
cd /home/can/Documents/rpg/agent/scratch/bodies/r5_alien
for s in $(echo $1 | sed 's/./& /g'); do python3 split.py src/$s.txt || exit 1; (cd ..; python3 parts.py r5_alien ${s}1 ${s}2 ${s}3 >/dev/null) || exit 1; done
python3 sheet.py look_$1.png ${2:-8} ${3:-col} $(echo $1 | sed 's/./r5_alien:& /g')
cd ..; python3 levels.py r5_alien $1; python3 align.py r5_alien $(echo $1 | sed 's/./& /g') | cut -c1-200
