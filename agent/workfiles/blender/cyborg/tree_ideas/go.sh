# go.sh <own_tree|underground>..: renders the ideas for the tree's redo here; PX: a px binary
cd "$(dirname "$0")"
for m in "$@"; do ( case $m in underground) export CELLS=640,560 GROUNDS=320,552;; esac
 SPOTS=$m.json timeout 560 blender -b --factory-startup -P ../../export.py -- $m.py $m.tri > $m.log 2>&1
 $PX raster $m.tri tree > $m.txt 2> $m.err
 echo $m rows $(wc -l < $m.txt) air: $(grep "starts in the air" $m.log | cut -d: -f2 | tr '\n' ';') faults $(grep -c "^structure" $m.err); grep -A2 "File.*$m.py\|\.inc\|kit" $m.log | tail -4 ) & done; wait
