# flora flowers: big flowers at the size of the user's sunflower (sheet 0,11: 1x2, 3 frames of 30
# ticks), from its own pieces (bash agent/workfiles/art/flora/flowers/recipe.sh <out dir>, from the repo
# root; PX: a built px tool, zig build px is the same). Per species (species.txt): the
# sunflower's stem and leaves below a cut row on its own 3 frames (the leaves flutter as
# theirs do), recolored or mirrored; over it a head (heads/), its rows above the split
# leaning a px right on frame 1 and nodding a px down on frame 2, as the sunflower's head
# does; or the user's head itself in another ramp. sheet.txt places the grids (px put).
set -e
out=${1:?out dir}
PX=${PX:-$PWD/zig-out/bin/px}
F=agent/workfiles/art/flora/flowers
mkdir -p "$out"
$PX get 0 11 3 2 | grep -v '^#' | grep -v '^$' | tr -d ' ' > "$out/sun.txt"
for f in 0 1 2; do cut -c$((f * 16 + 1))-$((f * 16 + 16)) "$out/sun.txt" > "$out/sun$f.txt"; done
blank=................
while read -r name head cut split sfrom sto flip hfrom hto; do
  [ "${name#\#}" = "$name" ] || continue
  [ "$flip" = flip ] && fl=" flip" || fl=""
  printf 'size 16 32\n' > "$out/t.spec"
  # a head is drawn (heads/<head>.txt) or stamped from pieces (heads/<head>.spec, compose)
  if [ -f $F/heads/$head.spec ]; then
    $PX compose $F/heads/$head.spec | grep -v '^$' | tr -d ' ' > "$out/head.$name"
  elif [ "$head" != sun ]; then
    cp $F/heads/$head.txt "$out/head.$name"
  fi
  for f in 0 1 2; do
    awk -v c="$cut" -v b=$blank 'NR <= c { print b; next } { print }' "$out/sun$f.txt" \
      > "$out/stem$f.txt"
    if [ "$sfrom" != - ]; then
      tr "$sfrom" "$sto" < "$out/stem$f.txt" > "$out/t" && mv "$out/t" "$out/stem$f.txt"
    fi
    printf 'frame\ngrid %s 0 0%s\n' "$out/stem$f.txt" "$fl" >> "$out/t.spec"
    if [ "$head" = sun ]; then
      head -n "$cut" "$out/sun$f.txt" | tr "$hfrom" "$hto" > "$out/head$f.txt"
      printf 'grid %s 0 0\n' "$out/head$f.txt" >> "$out/t.spec"
      continue
    fi
    head -n "$split" "$out/head.$name" > "$out/top.$name"
    tail -n +$((split + 1)) "$out/head.$name" > "$out/bot.$name"
    case $f in
      0) printf 'grid %s 0 0\n' "$out/top.$name" ;;
      1) printf 'grid %s 1 0\n' "$out/top.$name" ;;
      2) printf 'grid %s 0 1\n' "$out/top.$name" ;;
    esac >> "$out/t.spec"
    printf 'grid %s 0 %s\n' "$out/bot.$name" "$split" >> "$out/t.spec"
  done
  $PX compose "$out/t.spec" > "$out/$name.txt"
done < $F/species.txt
rm -f "$out/t.spec" "$out"/top.* "$out"/bot.* "$out"/head.* "$out"/stem?.txt "$out"/head?.txt
