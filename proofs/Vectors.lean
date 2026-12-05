import Proofs.Wrap
import Proofs.TreeBuy
import Proofs.Pieces
import Proofs.Health

/-! test vectors for tests/vectors.zig: `vectors <dir>` writes one file per model,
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

def full : Word := run 31 5 ++ run 1 4
def half : Word := run 15 5 ++ run 1 3
def half' : Word := run 15 5 ++ run 1 4
def bold97 : Word := run 12 7 .bold ++ run 1 1 .bold
def cursive89 : Word := run 14 5 .cursive ++ run 1 3 .cursive
def cursive90 : Word := run 14 5 .cursive ++ run 1 4 .cursive
def cursiveMid : Word := [(3, .plain), (4, .cursive), (2, .cursive), (5, .plain), (3, .bold)]
def cursiveEnd : Word := [(2, .plain), (3, .cursive), (4, .cursive)]
def boldWord : Word := run 2 7 .bold ++ run 1 2 .bold

example : wordPx full = cols := rfl
example : wordPx half + space + wordPx half = cols := rfl
example : wordPx half + space + wordPx half' = cols + 1 := rfl
example : wordPx bold97 + space + wordPx cursive89 = cols := rfl
example : wordPx bold97 + space + wordPx cursive90 = cols + 1 := rfl
example : wordPx cursiveMid = 22 ∧ wordPx cursiveEnd = 13 ∧ wordPx boldWord = 18 := ⟨rfl, rfl, rfl⟩

def edges : List (List Word) :=
  [[], [run 1 1], [full], [full, full], [half, half], [half, half'], [bold97, cursive89],
   [bold97, cursive90], [cursiveMid], [cursiveEnd], [boldWord],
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

/-! tree.txt: `# table` with every node as `parent,alt,cost` (-1 for none) in enum order, then
one buy sequence per line: `enhancers n,n,... => <code><enhancers left>,... / owned`, the codes
b bought, o owned, l locked, d too dear. pieces.txt: the state after n heart and stamina pieces.
health.txt: `hit h d => left died` and `heal h a full => value`. -/

def tableSpec : String :=
  "-1,-1,1 0,-1,1 1,-1,2 0,-1,1 3,-1,2 0,-1,1 5,-1,2 0,-1,1 7,-1,2 0,-1,1 9,-1,2 0,-1,1 11,-1,2 0,-1,1 13,-1,2 -1,-1,1 15,-1,1 16,-1,2 15,-1,1 18,-1,2 16,18,3 -1,-1,1 21,-1,1 22,-1,2 21,-1,1 24,-1,2 22,24,3 -1,-1,1 27,-1,1 28,-1,2 27,-1,1 30,-1,2 28,30,3 -1,-1,1 33,-1,1 -1,-1,1 35,-1,2 36,-1,2 37,-1,3 -1,-1,1 39,-1,2 40,-1,2 41,-1,3 -1,-1,1 43,-1,3 -1,-1,1 -1,-1,2 -1,-1,2 -1,-1,2 -1,-1,1 49,-1,3 -1,-1,1 51,-1,3 -1,-1,1 53,-1,3"

def optNat (s : String) : Option Nat := if s == "-1" then none else s.toNat?

def parseEntry (tok : String) : TreeBuy.Entry :=
  match tok.splitOn "," with
  | [p, a, c] => { parent := optNat p, alt := optNat a, cost := c.toNat! }
  | _ => { parent := none, alt := none, cost := 1 }

def realTable : TreeBuy.Table := (tableSpec.splitOn " ").map parseEntry

def codeChar : TreeBuy.Buy → String
  | .bought => "b" | .owned => "o" | .locked => "l" | .tooDear => "d"

def commas (xs : List Nat) : String := if xs.isEmpty then "-" else ",".intercalate (xs.map toString)

def treeLine (enh : Nat) (ns : List Nat) : String := Id.run do
  let mut s : TreeBuy.State := ⟨[], enh⟩
  let mut steps : List String := []
  for n in ns do
    let (s', r) := TreeBuy.buy realTable s n
    s := s'
    steps := steps ++ [codeChar r ++ toString s.enhancers]
  s!"{enh} {commas ns} => {",".intercalate steps} / {commas s.owned}"

def nodeCount : Nat := realTable.length

def randomBuys (seed : Nat) : Nat × List Nat := Id.run do
  let mut s := lcg seed
  let enh := if high s % 3 = 0 then high s / 3 % 111 else high s / 3 % 25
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

def treeCases : List (Nat × List Nat) :=
  let all := List.range nodeCount
  [(96, all), (93, all), (92, all), (96, all.reverse), (20, [21, 24, 26]), (20, [21, 22, 26]),
   (20, [21, 26, 21, 26]), (6, [15, 16, 17, 18, 19, 20]), (0, [0]), (1, [0, 0, 1]),
   (96, all ++ all)] ++
  all.map (fun n => (100, [n])) ++ all.map (fun n => (0, [n])) ++
  (List.range 300).map randomBuys

def piecesLine (n : Nat) : String :=
  let h := Pieces.addN 4 2 16 ⟨6, 0⟩ n
  let v := Pieces.addN 4 25 200 ⟨100, 0⟩ n
  s!"{n} => {h.value} {h.pieces} {v.value} {v.pieces}"

def piecesText : String :=
  "# per=4 heart cap=16 step=2 start=6 stamina cap=200 step=25 start=100\n" ++
  "\n".intercalate ((List.range 81).map piecesLine) ++ "\n"

def byteEdges : List Nat := [0, 1, 2, 5, 6, 16, 127, 128, 254, 255]

def healthLine (kind : Nat) (a b c : Nat) : String :=
  if kind = 0 then
    let (left, died) := Health.hit a b
    s!"hit {a} {b} => {left} {if died then 1 else 0}"
  else s!"heal {a} {b} {c} => {Health.heal a b c}"

def healthText : String := Id.run do
  let mut out := ["# hit health damage => left died; heal health amount full => value"]
  for a in byteEdges do
    for b in byteEdges do
      out := out ++ [healthLine 0 a b 0]
  for a in byteEdges do
    for b in byteEdges do
      out := out ++ [healthLine 1 a b 16, healthLine 1 a b 6, healthLine 1 a b 255]
  let mut s := 7
  for _ in [0:300] do
    s := lcg s
    let a := high s % 256
    s := lcg s
    let b := (if high s % 2 = 0 then high s / 2 % 8 else high s / 2 % 256)
    s := lcg s
    let c := high s % 256
    out := out ++ [healthLine 0 a b 0, healthLine 1 a b c]
  return "\n".intercalate out ++ "\n"

def files : List (String × String) :=
  ("wrap.txt", header cols perPage ++ "\n" ++
    "\n".intercalate (cases.map (render cols perPage)) ++ "\n") :: boxes.map boxFile ++
  [("tree.txt", "# table " ++ tableSpec ++ "\n" ++
     "\n".intercalate (treeCases.map fun (e, ns) => treeLine e ns) ++ "\n"),
   ("pieces.txt", piecesText), ("health.txt", healthText)]

def main (args : List String) : IO UInt32 := do
  match args with
  | ["check", dir] =>
    let mut bad := 0
    for (name, text) in files do
      let cur ← IO.FS.readFile (dir ++ "/" ++ name)
      if cur != text then
        IO.eprintln s!"{dir}/{name} differs from the model: proofs/.lake/build/bin/vectors {dir}"
        bad := 1
    return bad
  | [dir] =>
    for (name, text) in files do IO.FS.writeFile (dir ++ "/" ++ name) text
    return 0
  | _ =>
    IO.eprintln "usage: vectors [check] <dir>"
    return 2
