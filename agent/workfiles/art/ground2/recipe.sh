# ground2: the wide road's tiles, cut from the user's path tiles (sheet 3,0..4,5) and joined,
# nothing drawn (bash agent/workfiles/art/ground2/recipe.sh <out dir>, from the repo root; PX: the
# px tool, zig-out/bin/px after zig build install). Prints the row of tiles that
# goes to sheet 64,33 (px put 64 33 <out>/row.txt), names in art.zig way.
# pieces: the straights (3,0 along y, 3,1 along x, each the other turned), the corners
# 4,0 (w s), 4,1 (n w), 4,2 (n e), 4,3 (e s). Every tile is one of the user's tiles with
# quadrants (8x8) refilled by their sand: rows 5-10 of 3,1 (columns 5-10 of 3,0) are pure
# sand, joined in a new order and turned along their own repeat.
set -e
out=${1:?out dir}
PX=${PX:-$PWD/zig-out/bin/px}
mkdir -p "$out"
$PX get 3 0 2 6 | grep -v '^#' | grep . > "$out/user.txt"
# tile <tx> <ty>: the user's tile as 16 lines
tile() {
  awk -v r0=$(($2 * 16)) -v f=$(($1 - 2)) 'NR > r0 && NR <= r0 + 16 { split($0, a, " "); print a[f] }' \
    "$out/user.txt"
}
tile 3 0 > "$out/along_y.txt"
tile 3 1 > "$out/along_x.txt"
for t in "4 0 ws" "4 1 nw" "4 2 ne" "4 3 es"; do
  set -- $t
  tile $1 $2 > "$out/corner_$3.txt"
done
# sand along x: per line `row:turn`, the row of 3,1 turned left by `turn` px
sand_x() {
  for e in $1; do
    awk -v r=$((${e%%:*} + 1)) -v k=${e##*:} 'NR == r { print substr($0, k + 1) substr($0, 1, k) }' \
      "$out/along_x.txt"
  done
}
# sand along y: per column `col:turn`, the column of 3,0 turned up by `turn` px
sand_y() {
  awk -v spec="$1" 'BEGIN { n = split(spec, s, " ") }
    { line[NR - 1] = $0 }
    END {
      for (y = 0; y < 16; y++) {
        o = ""
        for (x = 1; x <= n; x++) {
          split(s[x], p, ":")
          o = o substr(line[(y + p[2]) % 16], p[1] + 1, 1)
        }
        print o
      }
    }' "$out/along_y.txt"
}
# quad <base> <src> <nw|ne|sw|se>...: base with those quadrants taken from src
quad() {
  local base=$1 src=$2
  shift 2
  awk -v qs="$*" 'BEGIN { n = split(qs, q, " ") }
    NR == FNR { src[FNR] = $0; next }
    {
      o = $0
      for (i = 1; i <= n; i++) {
        top = q[i] ~ /^n/; left = q[i] ~ /w$/
        if ((FNR <= 8) != top) continue
        c0 = left ? 1 : 9
        o = substr(o, 1, c0 - 1) substr(src[FNR], c0, 8) substr(o, c0 + 8)
      }
      print o
    }' "$src" "$base"
}
# the sand at the road's sides: the user's denser rows (5, 10, 6, 9); its worn middle: the
# sparse rows (8, 7, 9, 6), three ways each per axis: 3,0 is not 3,1 turned pixel for pixel,
# so x and y have their own middles, picked so no dashes touch across rows (the first specs
# stacked into diagonal stairs; search: lane-ground2 log)
outer="5:0 10:7 6:3 9:12 5:9 10:2 6:13 9:5 5:4 10:11 6:8 9:1 5:14 10:6 6:10 9:15"
mid_x_a="8:14 9:12 8:1 9:1 8:5 7:0 9:15 8:0 7:8 8:7 6:3 8:6 7:9 8:5 6:6 9:11"
mid_x_b="9:12 8:14 7:6 8:5 7:0 6:4 8:1 9:1 6:15 7:9 9:5 7:7 8:2 7:3 8:8 6:8"
mid_x_c="6:2 7:2 6:4 8:0 6:14 8:12 7:0 8:15 9:10 7:9 8:8 7:2 8:14 9:8 8:12 7:13"
mid_y_a="7:6 8:14 9:3 8:15 7:10 8:4 9:8 8:3 7:8 8:1 9:5 6:11 7:1 8:9 7:7 9:8"
mid_y_b="8:1 9:2 6:6 8:4 9:7 8:4 6:15 7:15 9:15 7:11 8:2 7:7 8:2 9:2 8:15 6:3"
mid_y_c="8:4 9:10 8:7 9:9 6:14 7:14 8:4 7:0 6:12 7:13 8:4 7:12 8:3 6:14 7:15 6:0"
# along y the specs are columns, col:turn
sand_x "$outer" > "$out/outer_x.txt"
sand_y "$outer" > "$out/outer_y.txt"
for m in a b c; do
  eval spec=\$mid_x_$m
  sand_x "$spec" > "$out/mid_x_$m.txt"
  eval spec=\$mid_y_$m
  sand_y "$spec" > "$out/mid_y_$m.txt"
done
quad "$out/along_x.txt" "$out/outer_x.txt" sw se > "$out/edge_n.txt"
quad "$out/along_x.txt" "$out/outer_x.txt" nw ne > "$out/edge_s.txt"
quad "$out/along_y.txt" "$out/outer_y.txt" ne se > "$out/edge_w.txt"
quad "$out/along_y.txt" "$out/outer_y.txt" nw sw > "$out/edge_e.txt"
# outer corners: a corner tile with its inner corner refilled
quad "$out/corner_ws.txt" "$out/outer_x.txt" sw > "$out/convex_ne.txt"
quad "$out/corner_nw.txt" "$out/outer_x.txt" nw > "$out/convex_se.txt"
quad "$out/corner_ne.txt" "$out/outer_x.txt" ne > "$out/convex_sw.txt"
quad "$out/corner_es.txt" "$out/outer_x.txt" se > "$out/convex_nw.txt"
# inner corners: sand with a corner tile's inner corner
quad "$out/outer_x.txt" "$out/corner_nw.txt" nw > "$out/concave_nw.txt"
quad "$out/outer_x.txt" "$out/corner_ne.txt" ne > "$out/concave_ne.txt"
quad "$out/outer_x.txt" "$out/corner_ws.txt" sw > "$out/concave_sw.txt"
quad "$out/outer_x.txt" "$out/corner_es.txt" se > "$out/concave_se.txt"
cd "$out"
paste -d '' edge_n.txt edge_s.txt edge_w.txt edge_e.txt convex_ne.txt convex_se.txt \
  convex_sw.txt convex_nw.txt concave_nw.txt concave_ne.txt concave_sw.txt concave_se.txt \
  mid_x_a.txt mid_x_b.txt mid_x_c.txt mid_y_a.txt mid_y_b.txt mid_y_c.txt > row.txt
