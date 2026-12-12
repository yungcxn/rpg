# flora: every grid from the user's pieces (bash agent/workfiles/art/flora/patches/recipe.sh <out dir>, from
# the repo root; needs px built: zig build install, then zig-out/bin/px as $PX). Pieces: the
# user's tree (sheet 4,11) cut into crown, lobes, trunk, bole, roots, bark; their tall grass
# mark (sheet 0,46). Then sheet.txt says where each grid goes (px put).
set -e
out=${1:?out dir}
PX=${PX:-$PWD/zig-out/bin/px}
F=agent/workfiles/art/flora/patches
mkdir -p "$out"
# whole ramp swaps of the crown (foliage navy green lime sand)
ramp() { tr ngls "$2" < $F/lobes.txt > "$out/lobes_$1.txt"; }
ramp autumn wuos
ramp gold glso
ramp blossom pieW
ramp dark kngl
for k in autumn gold blossom dark; do
  printf 'size 32 64\nframe\nsheet 4 11 2 4 0 0\ngrid %s 0 0\n' "$out/lobes_$k.txt" > "$out/t.spec"
  $PX compose "$out/t.spec" > "$out/tree_$k.txt"
done
$PX compose $F/short.txt > "$out/short.txt"
printf 'size 32 48\nframe\ngrid %s 0 0\ngrid %s 0 0\n' "$out/short.txt" "$out/lobes_gold.txt" \
  > "$out/t.spec"
$PX compose "$out/t.spec" > "$out/short_gold.txt"
$PX compose $F/tall.txt > "$out/tall.txt"
$PX compose $F/twin.txt > "$out/twin.txt"
# the tall grass mark in straw (wheat) and in green (reeds, the foxglove's leaves)
for c in u o s g l; do tr g $c < $F/mark.txt > "$out/mark_$c.txt"; done
# wheat: the mark three deep (green behind, sand over it; orange read loud to the judge),
# the middle one in two halves across the cell's sides so rows close up; 18 px tall
back=g mid=s front=s
wheat() {
  printf 'size 16 32\nframe\ngrid %s %s\ngrid %s %s\ngrid %s %s\ngrid %s %s\n' \
    "$out/mark_$back.txt" "$1" "$out/mark_$mid.txt" "$2" "$out/mark_$mid.txt" "$3" \
    "$out/mark_$front.txt" "$4" > "$out/t.spec"
  $PX compose "$out/t.spec"
}
wheat "1 12" "-7 14" "9 14" "1 16" > "$out/wheat_a.txt"
wheat "0 12 flip" "-8 14 flip" "8 14 flip" "0 16 flip" > "$out/wheat_b.txt"
wheat "-6 12" "1 14 flip" "1 14" "-1 16 flip" > "$out/wheat_c.txt"
$PX flora spikes 16 32 4 cattail 2 > "$out/cattails.txt"
$PX flora spikes 16 32 8 foxglove 3 > "$out/foxgloves.txt"
reeds() {
  printf 'size 16 32\nframe\ngrid %s %s\ngrid %s %s\ngrid %s %s\ngrid %s %s\ngrid %s 0 0%s\n' \
    "$out/mark_g.txt" "0 4$1" "$out/mark_l.txt" "1 6$1" "$out/mark_g.txt" "1 16$1" \
    "$out/mark_l.txt" "0 18$1" "$out/cattails.txt" "$1" > "$out/t.spec"
  $PX compose "$out/t.spec"
}
reeds "" > "$out/reeds_a.txt"
reeds " flip" > "$out/reeds_b.txt"
fox() {
  printf 'size 16 32\nframe\ngrid %s %s\ngrid %s %s\ngrid %s 0 0%s\n' \
    "$out/mark_g.txt" "0 16$1" "$out/mark_l.txt" "1 18$1" "$out/foxgloves.txt" "$1" \
    > "$out/t.spec"
  $PX compose "$out/t.spec"
}
fox "" > "$out/fox_a.txt"
fox " flip" > "$out/fox_b.txt"
# someone in it, someone beside it, the leg overlay's two frames (the lowest tile)
for k in wheat reeds fox; do
  $PX flora bend "$out/${k}_a.txt" parted 2 > "$out/${k}_parted.txt"
  $PX flora bend "$out/${k}_a.txt" lean 2 > "$out/${k}_lean.txt"
  # the leg band from two variants a px apart: dense enough that no leg shows through
  printf 'size 16 32\nframe\ngrid %s 0 0\ngrid %s 1 1\ngrid %s -1 2\n' "$out/${k}_a.txt" \
    "$out/${k}_b.txt" "$out/${k}_b.txt" > "$out/t.spec"
  $PX compose "$out/t.spec" > "$out/${k}_dense.txt"
  for f in 0 1; do
    $PX flora front "$out/${k}_dense.txt" 9 $f | grep -v '^#' | tail -16 > "$out/${k}_front$f.txt"
  done
done
# flower patches: four mixes, a 4x2, 4x2, 3x2 and 2x2 tile patch each
for m in meadow poppy buttercup lavender; do
  $PX flora patch 64 32 1 $m > "$out/patch_${m}_4a.txt"
  $PX flora patch 64 32 2 $m > "$out/patch_${m}_4b.txt"
  $PX flora patch 48 32 3 $m > "$out/patch_${m}_3.txt"
  $PX flora patch 32 32 4 $m > "$out/patch_${m}_2.txt"
done
rm -f "$out/t.spec"
