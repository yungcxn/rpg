import Proofs.Wrap
import Proofs.SkilltreeBuy
import Proofs.Pieces
import Proofs.Health
import Proofs.Fit
import Proofs.Flat
import Proofs.Roll
import Proofs.View
import Proofs.Slide

/-! test vectors for test/vector.zig: `vectors <dir>` writes one file per model,
`vectors check <dir>` fails when a file differs (the model or the cases changed without
the files). wrap.txt: a header with the constants, then one case per line: the words
(glyph tokens joined by `,`: px width in its style, then `b` bold or `c` cursive), ` => `,
the pages (`|` between pages, `/` between rows, ` ` between words). -/

open Wrap

abbrev Word := List Glyph

def token (g : Glyph) : String :=
  toString g.1 ++ match g.2 with
    | .plain => ""
    | .bold => "b"
    | .cursive => "c"

def word (w : Word) : String := ",".intercalate (w.map token)

def render (limit rowsPer : Nat) (ws : List Word) : String :=
  let ps := pages wordPx space limit rowsPer ws
  let out := "|".intercalate (ps.map fun p => "/".intercalate (p.map fun r =>
    " ".intercalate (r.map word)))
  " ".intercalate (ws.map word) ++ " => " ++ out

def header (limit rowsPer : Nat) : String :=
  s!"# cols={limit} space={space} gap={gap} slant={slant} kern={kern} rows={rowsPer}"

/-- a fixed pseudo random walk over word lists (a linear congruential generator); draws use
the high bits, the low bits of a power of two modulus repeat with short periods -/
def lcg (s : Nat) : Nat := (s * 1103515245 + 12345) % 2147483648

def high (s : Nat) : Nat := s / 65536

/-- the top 16 bits of the 31 bit state: a draw over all of u16 -/
def high16 (s : Nat) : Nat := s / 32768

/-- mostly plain words of 1 to 8 glyphs, some up to 35 glyphs, some bold, cursive or mixed;
a word ends before the glyph that would make it wider than `cols` -/
def randomWord (limit seed : Nat) : Word × Nat := Id.run do
  let mut s := lcg seed
  let len := if high s % 6 = 0 then 9 + high s / 6 % 27 else 1 + high s / 6 % 8
  s := lcg s
  let mode := high s % 10
  let start := high s / 10 % len
  let stop := start + 1 + high s / 100 % len
  let mut w : Word := []
  for i in [0:len] do
    s := lcg s
    let inRun := start ≤ i ∧ i < stop
    let any : Style := match high s / 5 % 3 with
      | 0 => .bold
      | 1 => .cursive
      | _ => .plain
    let st : Style := match mode with
      | 5 => any
      | 6 => .bold
      | 7 => .cursive
      | 8 => if inRun then .cursive else .plain
      | 9 => if inRun then .bold else .plain
      | _ => .plain
    let g := (1 + high s % (if st = .bold then 7 else 5), st)
    if wordPx (w ++ [g]) > limit then break
    w := w ++ [g]
  return (w, s)

def randomCase (limit seed : Nat) : List Word := Id.run do
  let mut s := lcg seed
  let n := high s % 41
  let mut ws := []
  for _ in [0:n] do
    let (w, s') := randomWord limit s
    s := s'
    ws := ws ++ [w]
  return ws

def run (n w : Nat) (s := Style.plain) : Word := List.replicate n (w, s)

def full : Word := run 49 5 ++ run 1 4
def half : Word := run 24 5 ++ run 1 3
def half' : Word := run 24 5 ++ run 1 4
def half'' : Word := run 24 5 ++ run 1 5
def bold97 : Word := run 12 7 .bold ++ run 1 1 .bold
def cursiveFit : Word := run 32 5 .cursive ++ run 1 4 .cursive
def cursiveOver : Word := run 32 5 .cursive ++ run 1 5 .cursive
def cursiveMid : Word := [(3, .plain), (4, .cursive), (2, .cursive), (5, .plain), (3, .bold)]
def cursiveEnd : Word := [(2, .plain), (3, .cursive), (4, .cursive)]
def boldWord : Word := run 2 7 .bold ++ run 1 2 .bold

example : wordPx full = cols := rfl
example : wordPx half + space + wordPx half' = cols := rfl
example : wordPx half + space + wordPx half'' = cols + 1 := rfl
example : wordPx bold97 + space + wordPx cursiveFit = cols := rfl
example : wordPx bold97 + space + wordPx cursiveOver = cols + 1 := rfl
example : wordPx cursiveMid = 22 ∧ wordPx cursiveEnd = 13 ∧ wordPx boldWord = 18 := ⟨rfl, rfl, rfl⟩

def edges : List (List Word) :=
  [[], [run 1 1], [full], [full, full], [half, half'], [half, half''], [bold97, cursiveFit],
   [bold97, cursiveOver], [cursiveMid], [cursiveEnd], [boldWord],
   [cursiveMid, cursiveEnd, boldWord, cursiveEnd, cursiveMid], List.replicate 150 (run 1 1),
   [full, full, full], [full, full, full, run 1 1],
   List.replicate 6 half, List.replicate 6 half ++ [run 1 1]]

def cases : List (List Word) := edges ++ (List.range 300).map (randomCase cols)

/-- the card about column (104 px, 8 rows) and a card name plate (34 px, 2 rows): the same
rows on other boxes, so the fit routine's limits are covered too -/
def boxes : List (String × Nat × Nat) := [("wrap_about.txt", 104, 8), ("wrap_name.txt", 34, 2)]

def boxFile (b : String × Nat × Nat) : String × String :=
  (b.1, header b.2.1 b.2.2 ++ "\n" ++
    "\n".intercalate (((List.range 200).map (randomCase b.2.1)).map (render b.2.1 b.2.2)) ++ "\n")

/-! skilltree.txt: `# table` with every node as `parent,alt,body,cost` (-1 for none) in enum order, then
one buy sequence per line: `enhancers n,n,... => <code><enhancers left>,... / owned`, the codes
b bought, o owned, l locked, s small body, d too dear. pieces.txt: the state after n heart and stamina pieces.
health.txt: `hit h d => left died`, `heal h a full => value`, `bar max => middles` and
`game e,e,... => full health pieces` (events `h<d>` hurt, `a<n>` heal, `p` heart piece, from a
fresh game: full 60, health 60). -/

def tableSpec : String :=
  "-1,-1,-1,1 0,-1,-1,1 1,-1,-1,2 0,-1,-1,1 3,-1,-1,2 0,-1,-1,1 5,-1,-1,2 0,-1,-1,1 7,-1,-1,2 0,-1,-1,1 9,-1,-1,2 0,-1,-1,1 11,-1,-1,2 0,-1,-1,1 13,-1,-1,2 0,-1,-1,1 15,-1,-1,2 0,-1,-1,1 17,-1,-1,2 0,-1,-1,1 19,-1,-1,2 0,-1,-1,1 21,-1,-1,2 0,-1,-1,1 23,-1,-1,2 -1,-1,-1,1 25,-1,-1,1 26,-1,-1,2 25,-1,-1,1 28,-1,-1,2 26,28,-1,3 -1,-1,-1,1 31,-1,-1,1 32,-1,-1,2 31,-1,-1,1 34,-1,-1,2 32,34,-1,3 -1,-1,-1,1 37,-1,-1,1 38,-1,-1,2 37,-1,-1,1 40,-1,-1,2 38,40,-1,3 -1,-1,-1,1 43,-1,-1,1 -1,-1,-1,1 45,-1,-1,3 -1,-1,45,1 47,-1,46,3 -1,-1,45,1 49,-1,46,3 -1,-1,45,1 51,-1,46,3 -1,-1,45,1 53,-1,46,3 -1,-1,45,1 55,-1,46,3 -1,-1,45,1 57,-1,46,3 -1,-1,45,1 59,-1,46,3 -1,-1,45,1 61,-1,46,3 -1,-1,45,1 63,-1,46,3 -1,-1,45,1 65,-1,46,3 -1,-1,45,1 67,-1,46,3 -1,-1,45,1 69,-1,46,3 -1,-1,-1,1 -1,-1,-1,1 72,-1,-1,3 -1,-1,72,2 74,-1,73,3 -1,-1,72,2 76,-1,73,3 -1,-1,72,2 78,-1,73,3 -1,-1,72,2 80,-1,73,3 -1,-1,72,2 82,-1,73,3 -1,-1,-1,1 84,-1,-1,3 -1,-1,84,1 86,-1,85,3 -1,-1,84,1 88,-1,85,3 -1,-1,84,1 90,-1,85,3 -1,-1,84,1 92,-1,85,3 -1,-1,84,1 94,-1,85,3 -1,-1,84,1 96,-1,85,3 -1,-1,84,1 98,-1,85,3 -1,-1,-1,1 100,-1,-1,3 -1,-1,-1,1 102,-1,-1,3 -1,-1,-1,1 104,-1,-1,3 -1,-1,-1,1 106,-1,-1,3 -1,-1,-1,1 108,-1,-1,3 -1,-1,-1,1 110,-1,-1,3 -1,-1,110,1 112,-1,111,3 -1,-1,110,1 114,-1,111,3 -1,-1,110,1 116,-1,111,3 -1,-1,110,1 118,-1,111,3 -1,-1,110,1 120,-1,111,3 -1,-1,110,1 122,-1,111,3 -1,-1,110,1 124,-1,111,3 -1,-1,110,1 126,-1,111,3 -1,-1,110,1 128,-1,111,3 -1,-1,110,1 130,-1,111,3"

def optNat (s : String) : Option Nat := if s == "-1" then none else s.toNat?

def parseEntry (tok : String) : SkilltreeBuy.Entry :=
  match tok.splitOn "," with
  | [p, a, b, c] => { parent := optNat p, alt := optNat a, body := optNat b, cost := c.toNat! }
  | _ => { parent := none, alt := none, body := none, cost := 1 }

def realTable : SkilltreeBuy.Table := (tableSpec.splitOn " ").map parseEntry

def codeChar : SkilltreeBuy.Buy → String
  | .bought => "b" | .owned => "o" | .locked => "l" | .smallBody => "s"
  | .tooDear => "d"

def commas (xs : List Nat) : String := if xs.isEmpty then "-" else ",".intercalate (xs.map toString)

def skilltreeLine (enh : Nat) (ns : List Nat) : String := Id.run do
  let mut s : SkilltreeBuy.State := ⟨[], enh⟩
  let mut steps : List String := []
  for n in ns do
    let (s', r) := SkilltreeBuy.buy realTable s n
    s := s'
    steps := steps ++ [codeChar r ++ toString s.enhancers]
  s!"{enh} {commas ns} => {",".intercalate steps} / {commas s.owned}"

def nodeCount : Nat := realTable.length

def randomBuys (seed : Nat) : Nat × List Nat := Id.run do
  let mut s := lcg seed
  let enh := if high s % 3 = 0 then high s / 3 % 250 else high s / 3 % 25
  s := lcg s
  let len := 1 + high s % 80
  let mode := high s / 80 % 3
  let mut ns := []
  for i in [0:len] do
    s := lcg s
    let a := high s % nodeCount
    s := lcg s
    let b := high s % nodeCount
    ns := ns ++ [match mode with
      | 0 => a
      | 1 => min a b
      | _ => (i * 3 + a % 4) % nodeCount]
  return (enh, ns)

def skilltreeCases : List (Nat × List Nat) :=
  let all := List.range nodeCount
  [(250, all), (247, all), (246, all), (247, all.reverse), (20, [31, 34, 36]), (20, [31, 32, 36]),
   (20, [31, 36, 31, 36]), (6, [25, 26, 27, 28, 29, 30]), (0, [0]), (1, [0, 0, 1]),
   (247, all ++ all)] ++
  all.map (fun n => (100, [n])) ++ all.map (fun n => (0, [n])) ++
  (List.range 300).map randomBuys

def piecesLine (n : Nat) : String :=
  let h := Pieces.addN 4 20 160 ⟨60, 0⟩ n
  let v := Pieces.addN 4 10 145 ⟨25, 0⟩ n
  s!"{n} => {h.value} {h.pieces} {v.value} {v.pieces}"

def piecesText : String :=
  "# per=4 heart cap=160 step=20 start=60 vessel cap=145 step=10 start=25\n" ++
  "\n".intercalate ((List.range 81).map piecesLine) ++ "\n"

def hpEdges : List Nat := [0, 1, 2, 9, 10, 11, 20, 60, 160, 255, 256, 1000, 65534, 65535]

/-- every whole half heart up to past the cap, and the hp beside a few -/
def fullEdges : List Nat := (List.range 18).map (· * 10) ++ [1, 9, 11, 19, 21, 59, 61, 159, 161]

def healthLine (kind : Nat) (a b c : Nat) : String :=
  if kind = 0 then
    let (left, died) := Health.hit a b
    s!"hit {a} {b} => {left} {if died then 1 else 0}"
  else s!"heal {a} {b} {c} => {Health.heal a b c}"

def evText : Health.Ev → String
  | .hurt d => s!"h{d}"
  | .heal a => s!"a{a}"
  | .piece => "p"

def gameLine (es : List Health.Ev) : String :=
  let g := Health.run 4 160 ⟨60, 60, 0⟩ es
  s!"game {",".intercalate (es.map evText)} => {g.full} {g.health} {g.pieces}"

def randomEvents (seed : Nat) : List Health.Ev := Id.run do
  let mut s := seed
  let mut es : List Health.Ev := []
  for _ in [0:40] do
    s := lcg s
    let k := high s % 6
    s := lcg s
    let n := high s % 90
    es := es ++ [match k with
      | 0 | 1 => Health.Ev.hurt n
      | 2 => Health.Ev.heal n
      | _ => Health.Ev.piece]
  return es

def gameCases : List (List Health.Ev) :=
  [[.hurt 60], [.hurt 50, .piece, .piece, .piece, .piece], [.hurt 20, .heal 10, .heal 90],
   List.replicate 40 .piece, List.replicate 40 .piece ++ [.hurt 160, .hurt 30],
   [.piece, .piece, .piece, .hurt 10, .piece], [.hurt 0, .heal 0], [.hurt 59, .heal 1]] ++
  (List.range 60).map (fun i => randomEvents (i + 1))

def healthText : String := Id.run do
  let mut out := ["# hit health damage => left died; heal health amount full => value"]
  for a in hpEdges do
    for b in hpEdges do
      out := out ++ [healthLine 0 a b 0]
  for a in hpEdges do
    for b in hpEdges do
      out := out ++ [healthLine 1 a b 160, healthLine 1 a b 60, healthLine 1 a b 65535]
  let mut s := 7
  for _ in [0:300] do
    s := lcg s
    let a := high16 s
    s := lcg s
    let small := high s % 2 = 0
    s := lcg s
    let b := if small then high s % 80 else high16 s
    s := lcg s
    let c := high16 s
    out := out ++ [healthLine 0 a b 0, healthLine 1 a b c]
  for full in [60, 80, 100, 120, 140, 160] do
    for a in fullEdges do
      for b in fullEdges do
        out := out ++ [healthLine 0 a b 0, healthLine 1 a b full]
  for m in [0, 9, 10, 24, 25, 35, 99, 100, 135, 144, 145, 200, 255] do
    out := out ++ [s!"bar {m} => {Health.barMiddles m}"]
  for es in gameCases do
    out := out ++ [gameLine es]
  return "\n".intercalate out ++ "\n"

/-! fit.txt (proofs/Proofs/Fit.lean, src/engine/text.zig Space.x_at, y_at, across, Stack):
`x w edge how l r => x across` (how 0 left, 1 center, 2 right), `y h edge t b => y inside`,
`across w edge x l r => 0 or 1`, `stack w h edge line how rows => 0 or 1` (rows
`l,r,t,b` joined by `;`, `-` a blank row). flat.txt (Flat.lean, measure.zig runs_around):
`cols rows grid sx sy => x y w h` (grid rows of color digits joined by `/`, a px outside the
grid is another color than any inside). -/

def alignOf : Nat → Fit.Align
  | 0 => .left
  | 1 => .center
  | _ => .right

def b2 (b : Bool) : String := if b then "1" else "0"

def xLine (w edge how : Nat) (e : Fit.Ext) : String :=
  let x := Fit.xAt w edge (alignOf how) e
  s!"x {w} {edge} {how} {e.l} {e.r} => {x} {b2 (decide (Fit.across w edge x e))}"

def yLine (h edge : Nat) (e : Fit.Ext) : String :=
  let y := Fit.yAt h e
  s!"y {h} {edge} {e.t} {e.b} => {y} {b2 (decide (edge ≤ y + e.t ∧ y + e.b ≤ (h : Int) - edge))}"

def acrossLine (w edge : Nat) (x : Int) (e : Fit.Ext) : String :=
  s!"across {w} {edge} {x} {e.l} {e.r} => {b2 (decide (Fit.across w edge x e))}"

def rowTok : Option Fit.Ext → String
  | none => "-"
  | some e => s!"{e.l},{e.r},{e.t},{e.b}"

def stackLine (w h edge line how : Nat) (rows : List (Option Fit.Ext)) : String :=
  let ok := Fit.stackFits w h edge line (alignOf how) rows
  s!"stack {w} {h} {edge} {line} {how} {";".intercalate (rows.map rowTok)} => {b2 ok}"

/-- a signed draw in [-n, n] -/
def signed (s n : Nat) : Int := Int.ofNat (high s % (2 * n + 1)) - n

def fitEdges : List Nat := [0, 1, 2, 3]
def fitWidths : List Nat := [0, 1, 2, 3, 8, 9]
def fitLefts : List Int := [-3, 0, 2]

def fitText : String := Id.run do
  let mut out := ["# placement vectors: x, y, across, stack (Fit.lean)"]
  for edge in fitEdges do
    for width in fitWidths do
      for l in fitLefts do
        for delta in [-2, -1, 0, 1, 2, 3] do
          let w := (width : Int) + 2 * edge + delta
          if w ≥ 0 then
            let e : Fit.Ext := ⟨l, l + width, 1, 1 + width⟩
            for how in [0, 1, 2] do
              out := out ++ [xLine w.toNat edge how e, yLine w.toNat edge e]
            for x in [-1, 0, 1, 4] do
              out := out ++ [acrossLine w.toNat edge x e]
  let mut s := 11
  for _ in [0:400] do
    s := lcg s
    let w := high s % 65536
    s := lcg s
    let edge := high s % 256
    s := lcg s
    let l := signed s 524288
    s := lcg s
    let width := high s % 70000
    s := lcg s
    let top := signed s 524288
    s := lcg s
    let tall := high s % 70000
    s := lcg s
    let e : Fit.Ext := ⟨l, l + width, top, top + tall⟩
    s := lcg s
    out := out ++ [xLine w edge (high s % 3) e, yLine w edge e,
      acrossLine w edge (signed s 70000) e]
  for _ in [0:600] do
    s := lcg s
    let n := 1 + high s % 6
    let mut rows : List (Option Fit.Ext) := []
    for _ in [0:n] do
      s := lcg s
      if high s % 5 = 0 then rows := rows ++ [none]
      else
        s := lcg s
        let l := signed s 4
        s := lcg s
        let width := 1 + high s % 40
        s := lcg s
        let t := signed s 2
        s := lcg s
        let tall := 1 + high s % 9
        rows := rows ++ [some ⟨l, l + width, t, t + tall⟩]
    s := lcg s
    let edge := high s % 3
    s := lcg s
    let line := 4 + high s % 9
    s := lcg s
    let how := high s % 3
    let widest := rows.foldl (fun m o => match o with | none => m | some e => max m e.w) 0
    s := lcg s
    let w := (widest + 2 * edge + signed s 2).toNat
    let whole := Fit.wholeH (Fit.run w edge line (alignOf how) {} rows).whole
    s := lcg s
    let h := if high s % 4 = 0 then 0 else (whole + 2 * edge + signed s 2).toNat
    out := out ++ [stackLine w h edge line how rows]
  return "\n".intercalate out ++ "\n"

def gridText (g : List (List Nat)) : String := "/".intercalate (g.map fun r =>
  "".intercalate (r.map toString))

def pxAt (g : List (List Nat)) (x y : Nat) : Nat := ((g[y]?).bind (·[x]?)).getD 255

def flatLine (g : List (List Nat)) (sx sy : Nat) : String :=
  let c := pxAt g sx sy
  let fuel := 64
  let x0 := Flat.runStart (fun x => pxAt g x sy) c sx
  let x1 := Flat.runEnd (fun x => pxAt g x sy) c (sx + 1) fuel
  let y0 := Flat.runStart (fun y => pxAt g sx y) c sy
  let y1 := Flat.runEnd (fun y => pxAt g sx y) c (sy + 1) fuel
  s!"{(g.head?.map List.length).getD 0} {g.length} {gridText g} {sx} {sy} => " ++
    s!"{x0} {y0} {x1 - x0} {y1 - y0}"

/-- plates drawn as solid rectangles (the walks must give exactly the rectangle) and noise -/
def flatText : String := Id.run do
  let mut out := ["# cols rows grid sx sy => x y w h (flat_rect runs, Flat.lean)"]
  let mut s := 5
  for _ in [0:500] do
    s := lcg s
    let cols := 1 + high s % 9
    s := lcg s
    let rows := 1 + high s % 9
    let mut g : List (List Nat) := []
    for _ in [0:rows] do
      let mut row : List Nat := []
      for _ in [0:cols] do
        s := lcg s
        row := row ++ [if high s % 3 = 0 then high s / 3 % 3 else 0]
      g := g ++ [row]
    s := lcg s
    let sx := high s % cols
    s := lcg s
    let sy := high s % rows
    out := out ++ [flatLine g sx sy]
  for _ in [0:300] do
    s := lcg s
    let cols := 3 + high s % 8
    s := lcg s
    let rows := 3 + high s % 8
    s := lcg s
    let x0 := high s % cols
    s := lcg s
    let x1 := x0 + 1 + high s % (cols - x0)
    s := lcg s
    let y0 := high s % rows
    s := lcg s
    let y1 := y0 + 1 + high s % (rows - y0)
    let g := (List.range rows).map fun y => (List.range cols).map fun x =>
      if x0 ≤ x ∧ x < x1 ∧ y0 ≤ y ∧ y < y1 then 1 else 0
    s := lcg s
    out := out ++ [flatLine g (x0 + high s % (x1 - x0)) (y0 + high s / 7 % (y1 - y0))]
  return "\n".intercalate out ++ "\n"

def files : List (String × String) :=
  ("wrap.txt", header cols perPage ++ "\n" ++
    "\n".intercalate (cases.map (render cols perPage)) ++ "\n") :: boxes.map boxFile ++
  [("skilltree.txt", "# table " ++ tableSpec ++ "\n" ++
     "\n".intercalate (skilltreeCases.map fun (e, ns) => skilltreeLine e ns) ++ "\n"),
   ("pieces.txt", piecesText), ("health.txt", healthText), ("fit.txt", fitText),
   ("flat.txt", flatText)]

/-! roll.txt: the crab's roll (Proofs/Roll.lean): `speed gap ticks => travelled left slamTick`,
the pixels moved in that many ticks, the gap left and the tick the stop comes on. -/

def rollLine (s g n : Nat) : String :=
  let r := Roll.run s n g
  s!"{s} {g} {n} => {r.1} {r.2} {g / s}"

def rollText : String := Id.run do
  let mut out : List String := []
  for s in [1, 2, 3, 5] do
    for g in [0, 1, 2, 3, 4, 5, 6, 7, 9, 16, 17, 100] do
      for n in [0, 1, 2, 3, 5, 8, 50, 120] do
        out := out ++ [rollLine s g n]
  let mut seed := 11
  for _ in [0:200] do
    seed := lcg seed
    let s := 1 + high seed % 6
    seed := lcg seed
    let g := high seed % 400
    seed := lcg seed
    let n := high seed % 200
    out := out ++ [rollLine s g n]
  return "# speed gap ticks => travelled left slamTick\n" ++ "\n".intercalate out ++ "\n"

def rollFiles : List (String × String) := [("roll.txt", rollText)]

/-! view.txt: the view fit (Proofs/View.lean): `width height => scale viewW viewH barX barY`. -/

def viewLine (w h : Nat) : String :=
  s!"{w} {h} => {View.scale w h} {View.viewW w h} {View.viewH w h} {View.barX w h} {View.barY w h}"

def viewText : String := Id.run do
  let mut out : List String := []
  let sizes : List (Nat × Nat) := [(1920, 1080), (1366, 768), (1280, 720), (2560, 1440),
    (3840, 2160), (5120, 1440), (3440, 1440), (1600, 1200), (1024, 768), (1920, 1200),
    (1440, 900), (2560, 1600), (1680, 1050), (1276, 698), (1280, 1440), (1778, 1000),
    (854, 480), (1024, 576), (320, 160), (319, 159), (300, 100), (0, 0), (1, 1), (640, 360),
    (960, 540), (1280, 800), (2048, 1536), (1080, 1920), (7680, 4320)]
  for (w, h) in sizes do out := out ++ [viewLine w h]
  let mut seed := 23
  for _ in [0:400] do
    seed := lcg seed
    let w := high seed % 8000
    seed := lcg seed
    let h := high seed % 5000
    out := out ++ [viewLine w h]
  return "# width height => scale viewW viewH barX barY\n" ++ "\n".intercalate out ++ "\n"

/-! slide.txt: the stepped mover (Proofs/Slide.lean) on a 6 by 6 tile grid, solid outside:
`mask x y stepX stepY boxX boxY boxW boxH => endX endY stopX stopY`, positions and steps in
subpixels (256 a px), bit ty * 6 + tx of the mask a solid tile. -/

def gridSolid (mask : Nat) : Slide.Solid := fun tx ty =>
  decide (tx < 0 ∨ ty < 0 ∨ 6 ≤ tx ∨ 6 ≤ ty) || (mask >>> (ty * 6 + tx).toNat) % 2 == 1

def slideLine (mask : Nat) (x y sx sy ox oy w h : Int) : String :=
  let (ex, ey, stopX, stopY) := Slide.slide (gridSolid mask) x y sx sy ox oy w h
  let flag (b : Bool) : Nat := if b then 1 else 0
  s!"{mask} {x} {y} {sx} {sy} {ox} {oy} {w} {h} => {ex} {ey} {flag stopX} {flag stopY}"

/-- 36 random bits, about a quarter set -/
def sparseMask (seed : Nat) : Nat × Nat := Id.run do
  let mut seed := seed
  let mut masks : List Nat := []
  for _ in [0:2] do
    let mut mask := 0
    for _ in [0:3] do
      seed := lcg seed
      mask := mask * 4096 + high seed % 4096
    masks := masks ++ [mask]
  return (masks[0]! &&& masks[1]!, seed)

def slideText : String := Id.run do
  let wall : Nat := 1 <<< 8
  let mut out : List String := [
    slideLine wall 4096 4096 (48 * 256) 5 0 0 8 8,
    slideLine wall 4096 4096 (-(3 * 256 + 128)) (20 * 256 + 64) 0 0 8 8,
    slideLine wall (34 * 256) (18 * 256) 0 (3 * 256) 0 0 8 8,
    slideLine wall 0 0 (-256) 0 0 0 8 8,
    slideLine wall 4096 4096 100 (-100) 0 0 8 8,
    slideLine 0 (40 * 256 + 255) (40 * 256) 1 0 2 3 12 5,
    slideLine 0 (10 * 256) (10 * 256) (200 * 256) (-150 * 256) 0 0 1 1,
    slideLine wall (20 * 256) (40 * 256) (20 * 256) (-30 * 256) 1 2 6 4]
  let mut seed := 31
  for _ in [0:800] do
    let (mask, next) := sparseMask seed
    seed := lcg next
    let x : Int := (high seed % (112 * 256) : Nat) - 8 * 256
    seed := lcg seed
    let y : Int := (high seed % (112 * 256) : Nat) - 8 * 256
    seed := lcg seed
    let sx : Int := (high seed % (96 * 256) : Nat) - 48 * 256
    seed := lcg seed
    let sy : Int := (high seed % (96 * 256) : Nat) - 48 * 256
    seed := lcg seed
    let ox : Int := high seed % 9
    seed := lcg seed
    let oy : Int := high seed % 9
    seed := lcg seed
    let w : Int := 1 + high seed % 16
    seed := lcg seed
    let h : Int := 1 + high seed % 16
    out := out ++ [slideLine mask x y sx sy ox oy w h]
  return "# mask x y stepX stepY boxX boxY boxW boxH => endX endY stopX stopY\n" ++
    "\n".intercalate out ++ "\n"

def main (args : List String) : IO UInt32 := do
  match args with
  | ["check", dir] =>
    let mut bad := 0
    for (name, text) in files ++ rollFiles ++ [("view.txt", viewText), ("slide.txt", slideText)] do
      let cur ← IO.FS.readFile (dir ++ "/" ++ name)
      if cur != text then
        IO.eprintln s!"{dir}/{name} differs from the model: proofs/.lake/build/bin/vectors {dir}"
        bad := 1
    return bad
  | [dir] =>
    for (name, text) in files ++ rollFiles ++ [("view.txt", viewText), ("slide.txt", slideText)] do IO.FS.writeFile (dir ++ "/" ++ name) text
    return 0
  | _ =>
    IO.eprintln "usage: vectors [check] <dir>"
    return 2
