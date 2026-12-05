import Proofs.Wrap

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

def files : List (String × String) :=
  ("wrap.txt", header cols perPage ++ "\n" ++
    "\n".intercalate (cases.map (render cols perPage)) ++ "\n") :: boxes.map boxFile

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
