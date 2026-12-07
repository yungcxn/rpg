/-
dialogue rows (src/game/ui/dialogue.zig, src/game/ui/text.zig): a word is a list of glyphs of a
variable width font in three styles, the pen of text.zig gives its px; the greedy pass puts
words on rows of up to `cols` px with `sp` px between two words, rows go to pages of up to
`perPage`. Vectors.lean renders cases from the model, tests/vectors.zig replays them.
-/
namespace Wrap

/-- the constants of the zig code; the row theorems hold for any sp, cols and perPage -/
def gap := 1
def slant := 2
def kern := 1
def space := 3
def cols := 298
def perPage := 3

inductive Style
  | plain
  | bold
  | cursive
  deriving DecidableEq

/-- drawn px width in its own style (bold glyphs are drawn apart) and the style -/
abbrev Glyph := Nat × Style

/-- px a glyph leans right past its box -/
def overhang : Style → Nat
  | .cursive => slant
  | _ => 0

structure Pen where
  x : Nat := 0
  right : Nat := 0
  prev : Option Style := none

/-- the glyph's x and the pen after it; a cursive run ending inside a word moves on by
`kern` so the lean of its x-height letters does not touch the next glyph -/
def Pen.put (p : Pen) (g : Glyph) : Nat × Pen :=
  let gx := if p.prev = some .cursive ∧ g.2 ≠ .cursive then p.x + kern else p.x
  (gx, ⟨gx + g.1 + gap, gx + g.1 + overhang g.2, some g.2⟩)

def step (p : Pen) (g : Glyph) : Pen := (p.put g).2

def wordPx (gs : List Glyph) : Nat := (gs.foldl step {}).right

/-- the drawn box [x, x + w) of each glyph -/
def Pen.boxes (p : Pen) : List Glyph → List (Nat × Nat)
  | [] => []
  | g :: gs => ((p.put g).1, (p.put g).1 + g.1) :: (step p g).boxes gs

def boxes (gs : List Glyph) : List (Nat × Nat) := Pen.boxes {} gs

/-- px of a row: its words and `sp` px between each two -/
def width (sp : Nat) (r : List Nat) : Nat := r.sum + sp * (r.length - 1)

/-- the greedy pass; `row` is the open row, newest word first -/
def go (px : α → Nat) (sp cols : Nat) : List α → List α → List (List α)
  | [], row => [row.reverse]
  | w :: ws, row =>
    if row ≠ [] ∧ width sp (row.map px) + sp + px w > cols then
      row.reverse :: go px sp cols ws [w]
    else go px sp cols ws (w :: row)

def rows (px : α → Nat) (sp cols : Nat) (ws : List α) : List (List α) := go px sp cols ws []

/-- rows in groups of `n`, the last group may be short -/
def chunks : Nat → List α → List (List α)
  | 0, xs => [xs]
  | _ + 1, [] => []
  | n + 1, x :: xs => (x :: xs).take (n + 1) :: chunks (n + 1) ((x :: xs).drop (n + 1))
termination_by _ xs => xs.length
decreasing_by simp; omega

/-- pages as the game shows them -/
def pages (px : α → Nat) (sp cols perPage : Nat) (ws : List α) : List (List (List α)) :=
  chunks perPage (rows px sp cols ws)

/-- every row after the first starts with a word that did not fit on the row before -/
def Greedy (px : α → Nat) (sp cols : Nat) : List (List α) → Prop
  | a :: b :: rest =>
    (∃ w t, b = w :: t ∧ width sp (a.map px) + sp + px w > cols) ∧ Greedy px sp cols (b :: rest)
  | _ => True

theorem put_x (p : Pen) (g : Glyph) : p.x ≤ (p.put g).1 := by
  unfold Pen.put; split <;> simp

/-- the last glyph's lean ends the word past every pen position before it -/
theorem foldl_right (p : Pen) (gs : List Glyph) (h : gs ≠ []) :
    p.x ≤ (gs.foldl step p).right := by
  induction gs generalizing p with
  | nil => contradiction
  | cons g gs ih =>
    have hx := put_x p g
    cases gs with
    | nil => simp only [List.foldl, step, Pen.put] at hx ⊢; omega
    | cons g' gs' =>
      have := ih (step p g) (by simp)
      simp only [List.foldl_cons] at this ⊢
      simp only [step, Pen.put] at this hx ⊢; omega

theorem boxes_inside (p : Pen) (gs : List Glyph) :
    ∀ b ∈ p.boxes gs, p.x ≤ b.1 ∧ b.2 ≤ (gs.foldl step p).right := by
  induction gs generalizing p with
  | nil => simp [Pen.boxes]
  | cons g gs ih =>
    intro b hb
    have hx := put_x p g
    simp only [Pen.boxes, List.mem_cons] at hb
    rcases hb with rfl | hb
    · cases gs with
      | nil => simp only [List.foldl, step, Pen.put] at hx ⊢; omega
      | cons g' gs' =>
        have := foldl_right (step p g) (g' :: gs') (by simp)
        simp only [List.foldl_cons] at this ⊢
        simp only [step, Pen.put] at this hx ⊢; omega
    · have := ih (step p g) b hb
      simp only [List.foldl_cons]
      simp only [step, Pen.put] at this hx ⊢; omega

/-- glyph boxes of a word do not overlap and stay inside [0, wordPx) -/
theorem boxes_apart (gs : List Glyph) :
    (boxes gs).Pairwise (fun a b => a.2 ≤ b.1) ∧ ∀ b ∈ boxes gs, b.2 ≤ wordPx gs := by
  refine ⟨?_, fun b hb => (boxes_inside {} gs b hb).2⟩
  suffices ∀ p : Pen, (p.boxes gs).Pairwise (fun a b => a.2 ≤ b.1) from this {}
  induction gs with
  | nil => simp [Pen.boxes]
  | cons g gs ih =>
    intro p
    simp only [Pen.boxes, List.pairwise_cons]
    refine ⟨fun b hb => ?_, ih (step p g)⟩
    have := (boxes_inside (step p g) gs b hb).1
    simp only [step, Pen.put] at this ⊢; omega

theorem width_reverse (sp : Nat) (r : List Nat) : width sp r.reverse = width sp r := by
  simp [width, List.sum_reverse]

theorem width_cons (sp w : Nat) (r : List Nat) (h : r ≠ []) :
    width sp (w :: r) = width sp r + sp + w := by
  cases r with
  | nil => contradiction
  | cons x xs => simp [width, Nat.mul_add]; omega

/-- no word is lost, none is added, the order holds -/
theorem go_flatten (px : α → Nat) (sp cols : Nat) (ws row : List α) :
    (go px sp cols ws row).flatten = row.reverse ++ ws := by
  induction ws generalizing row with
  | nil => simp [go]
  | cons w ws ih =>
    by_cases hb : row ≠ [] ∧ width sp (row.map px) + sp + px w > cols
    · simp [go, hb, ih]
    · simp only [go, ite_eq_right hb, ih]; simp

theorem rows_flatten (px : α → Nat) (sp cols : Nat) (ws : List α) :
    (rows px sp cols ws).flatten = ws := by
  simp [rows, go_flatten]

/-- every row fits when every word does -/
theorem go_fits (px : α → Nat) (sp cols : Nat) (ws row : List α)
    (hw : ∀ w ∈ ws, px w ≤ cols) (hrow : width sp (row.map px) ≤ cols) :
    ∀ r ∈ go px sp cols ws row, width sp (r.map px) ≤ cols := by
  induction ws generalizing row with
  | nil => simp [go, width_reverse, hrow]
  | cons w ws ih =>
    have hw1 : px w ≤ cols := hw w (by simp)
    have hrest : ∀ v ∈ ws, px v ≤ cols := fun v hv => hw v (by simp [hv])
    by_cases hb : row ≠ [] ∧ width sp (row.map px) + sp + px w > cols
    · simp only [go, ite_eq_left hb]
      intro r hr
      simp only [List.mem_cons] at hr
      rcases hr with rfl | hr
      · simpa [width_reverse] using hrow
      · exact ih [w] hrest (by simp [width]; omega) r hr
    · simp only [go, ite_eq_right hb]
      apply ih (w :: row) hrest
      by_cases hn : row = []
      · subst hn; simp [width]; omega
      · have : width sp (row.map px) + sp + px w ≤ cols := by
          apply Nat.le_of_not_gt
          intro hc
          exact hb ⟨hn, hc⟩
        rw [List.map_cons, width_cons sp (px w) (row.map px) (by simpa using hn)]; omega

theorem rows_fit (px : α → Nat) (sp cols : Nat) (ws : List α) (hw : ∀ w ∈ ws, px w ≤ cols) :
    ∀ r ∈ rows px sp cols ws, width sp (r.map px) ≤ cols :=
  go_fits px sp cols ws [] hw (by simp [width])

/-- the open row leads the next row the pass emits -/
theorem go_head (px : α → Nat) (sp cols : Nat) (ws row : List α) (h : row ≠ []) :
    ∃ t rest, go px sp cols ws row = (row.reverse ++ t) :: rest := by
  induction ws generalizing row with
  | nil => exact ⟨[], [], by simp [go]⟩
  | cons v vs ih =>
    by_cases hb : row ≠ [] ∧ width sp (row.map px) + sp + px v > cols
    · exact ⟨[], go px sp cols vs [v], by simp [go, hb]⟩
    · obtain ⟨t, rest, he⟩ := ih (v :: row) (by simp)
      exact ⟨v :: t, rest, by simp only [go, ite_eq_right hb, he]; simp⟩

/-- greedy: a row ends only when the next word would not fit on it -/
theorem go_greedy (px : α → Nat) (sp cols : Nat) (ws row : List α) :
    Greedy px sp cols (go px sp cols ws row) := by
  induction ws generalizing row with
  | nil => simp [go, Greedy]
  | cons w ws ih =>
    by_cases hb : row ≠ [] ∧ width sp (row.map px) + sp + px w > cols
    · simp only [go, ite_eq_left hb]
      obtain ⟨t, rest, he⟩ := go_head px sp cols ws [w] (by simp)
      have hih := ih [w]
      rw [he] at hih ⊢
      exact ⟨⟨w, t, by simp, by simpa [width_reverse] using hb.2⟩, hih⟩
    · simp only [go, ite_eq_right hb]
      exact ih (w :: row)

theorem rows_greedy (px : α → Nat) (sp cols : Nat) (ws : List α) :
    Greedy px sp cols (rows px sp cols ws) :=
  go_greedy px sp cols ws []

/-- pages hold the rows in order -/
theorem chunks_flatten (n : Nat) (xs : List α) : (chunks n xs).flatten = xs := by
  fun_induction chunks n xs with
  | case1 => simp
  | case2 => simp
  | case3 n x xs ih => simp only [List.flatten_cons, ih]; exact List.take_append_drop _ _

/-- each page holds 1 to `n` rows -/
theorem chunks_size (n : Nat) (xs : List α) (hn : 0 < n) :
    ∀ p ∈ chunks n xs, 0 < p.length ∧ p.length ≤ n := by
  fun_induction chunks n xs with
  | case1 => omega
  | case2 => simp
  | case3 n x xs ih =>
    intro p hp
    simp only [List.mem_cons] at hp
    rcases hp with rfl | hp
    · simp; omega
    · exact ih (by omega) p hp

theorem pages_flatten (px : α → Nat) (sp cols perPage : Nat) (ws : List α) :
    ((pages px sp cols perPage ws).flatten).flatten = ws := by
  simp [pages, chunks_flatten, rows_flatten]

theorem pages_fit (px : α → Nat) (sp cols perPage : Nat) (ws : List α)
    (hw : ∀ w ∈ ws, px w ≤ cols) (hp : 0 < perPage) :
    ∀ p ∈ pages px sp cols perPage ws, 0 < p.length ∧ p.length ≤ perPage ∧
      ∀ r ∈ p, width sp (r.map px) ≤ cols := by
  intro p hmem
  obtain ⟨h0, h1⟩ := chunks_size perPage _ hp p hmem
  refine ⟨h0, h1, fun r hr => rows_fit px sp cols ws hw r ?_⟩
  rw [← chunks_flatten perPage (rows px sp cols ws)]
  exact List.mem_flatten.mpr ⟨p, hmem, hr⟩

end Wrap
