import Proofs.Wrap

/-! test vectors for tests/vectors.zig: `vectors <dir>` writes one file per model,
`vectors check <dir>` fails when a file differs (the model or the cases changed without
the files). wrap.txt: one case per line: words, ` => `, the pages (`|` between pages, `/`
between rows). -/

def cols := 30
def perPage := 3

def word (i len : Nat) : String :=
  String.ofList (List.replicate len (Char.ofNat (65 + i % 26)))

def render (ws : List Nat) : String :=
  let words := ws.mapIdx fun i len => word i len
  let input := " ".intercalate words
  -- rows hold lengths; take the words back in order
  let rec take (rows : List (List Nat)) (ws : List String) : List (List String) :=
    match rows with
    | [] => []
    | r :: rs => ws.take r.length :: take rs (ws.drop r.length)
  let rows := take (Wrap.rows cols ws) words
  let pageRows := Wrap.chunks perPage rows
  let out := "|".intercalate (pageRows.map fun p => "/".intercalate (p.map (" ".intercalate)))
  input ++ " => " ++ out

/-- a fixed pseudo random walk over word lists (a linear congruential generator) -/
def lcg (s : Nat) : Nat := (s * 1103515245 + 12345) % 2147483648

def randomCase (seed : Nat) : List Nat := Id.run do
  let mut s := seed
  s := lcg s
  let n := s % 40
  let mut ws := []
  for _ in [0:n] do
    s := lcg s
    ws := ws ++ [1 + s % cols]
  return ws

def edges : List (List Nat) :=
  [[], [1], [cols], [cols, cols], [14, 15], [14, 16], [15, 15], [29, 1], [1, 29, 1],
   List.replicate 10 2, List.replicate 30 1, List.replicate 3 cols ++ [1],
   [10, 9, 9, 10, 9, 9, 10, 9, 9, 1]]

def cases : List (List Nat) := edges ++ (List.range 300).map randomCase

def files : List (String × String) :=
  [("wrap.txt", "\n".intercalate (cases.map render) ++ "\n")]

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
