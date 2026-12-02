/-
dialogue.wrap (src/game/dialogue.zig): greedy word wrap into rows of up to `cols` glyphs,
rows grouped into pages of up to `perPage`. The model works on word lengths; Vectors.lean
renders words from them and tests/vectors.zig replays the cases against the zig code.
-/
namespace Wrap

/-- glyphs of a row: the words and one space between each two -/
def width (r : List Nat) : Nat := r.sum + (r.length - 1)

/-- the greedy pass; `row` is the open row, newest word first -/
def go (cols : Nat) : List Nat → List Nat → List (List Nat)
  | [], row => [row.reverse]
  | w :: ws, row =>
    if row ≠ [] ∧ width row + 1 + w > cols then row.reverse :: go cols ws [w]
    else go cols ws (w :: row)

def rows (cols : Nat) (ws : List Nat) : List (List Nat) := go cols ws []

/-- rows in groups of `n`, the last group may be short -/
def chunks : Nat → List α → List (List α)
  | 0, xs => [xs]
  | _ + 1, [] => []
  | n + 1, x :: xs => (x :: xs).take (n + 1) :: chunks (n + 1) ((x :: xs).drop (n + 1))
termination_by _ xs => xs.length
decreasing_by simp; omega

/-- pages as the game shows them -/
def pages (cols perPage : Nat) (ws : List Nat) : List (List (List Nat)) :=
  chunks perPage (rows cols ws)

/-- every row after the first starts with a word that did not fit on the row before -/
def Greedy (cols : Nat) : List (List Nat) → Prop
  | a :: b :: rest => (∃ w t, b = w :: t ∧ width a + 1 + w > cols) ∧ Greedy cols (b :: rest)
  | _ => True

theorem width_reverse (r : List Nat) : width r.reverse = width r := by
  simp [width, List.sum_reverse]

theorem width_cons (w : Nat) (r : List Nat) (h : r ≠ []) :
    width (w :: r) = width r + 1 + w := by
  cases r with
  | nil => contradiction
  | cons x xs => simp [width]; omega

/-- no word is lost, none is added, the order holds -/
theorem go_flatten (cols : Nat) (ws row : List Nat) :
    (go cols ws row).flatten = row.reverse ++ ws := by
  induction ws generalizing row with
  | nil => simp [go]
  | cons w ws ih =>
    by_cases hb : row ≠ [] ∧ width row + 1 + w > cols
    · simp [go, hb, ih]
    · simp only [go, ite_eq_right hb, ih]; simp

theorem rows_flatten (cols : Nat) (ws : List Nat) : (rows cols ws).flatten = ws := by
  simp [rows, go_flatten]

/-- every row fits when every word does -/
theorem go_fits (cols : Nat) (ws row : List Nat) (hw : ∀ w ∈ ws, w ≤ cols)
    (hrow : width row ≤ cols) : ∀ r ∈ go cols ws row, width r ≤ cols := by
  induction ws generalizing row with
  | nil => simp [go, width_reverse, hrow]
  | cons w ws ih =>
    have hw1 : w ≤ cols := hw w (by simp)
    have hrest : ∀ v ∈ ws, v ≤ cols := fun v hv => hw v (by simp [hv])
    by_cases hb : row ≠ [] ∧ width row + 1 + w > cols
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
      · have : width row + 1 + w ≤ cols := by
          apply Nat.le_of_not_gt
          intro hc
          exact hb ⟨hn, hc⟩
        rw [width_cons w row hn]; omega

theorem rows_fit (cols : Nat) (ws : List Nat) (hw : ∀ w ∈ ws, w ≤ cols) :
    ∀ r ∈ rows cols ws, width r ≤ cols :=
  go_fits cols ws [] hw (by simp [width])

/-- the open row leads the next row the pass emits -/
theorem go_head (cols : Nat) (ws row : List Nat) (h : row ≠ []) :
    ∃ t rest, go cols ws row = (row.reverse ++ t) :: rest := by
  induction ws generalizing row with
  | nil => exact ⟨[], [], by simp [go]⟩
  | cons v vs ih =>
    by_cases hb : row ≠ [] ∧ width row + 1 + v > cols
    · exact ⟨[], go cols vs [v], by simp [go, hb]⟩
    · obtain ⟨t, rest, he⟩ := ih (v :: row) (by simp)
      exact ⟨v :: t, rest, by simp only [go, ite_eq_right hb, he]; simp⟩

/-- greedy: a row ends only when the next word would not fit on it -/
theorem go_greedy (cols : Nat) (ws row : List Nat) : Greedy cols (go cols ws row) := by
  induction ws generalizing row with
  | nil => simp [go, Greedy]
  | cons w ws ih =>
    by_cases hb : row ≠ [] ∧ width row + 1 + w > cols
    · simp only [go, ite_eq_left hb]
      obtain ⟨t, rest, he⟩ := go_head cols ws [w] (by simp)
      have hih := ih [w]
      rw [he] at hih ⊢
      exact ⟨⟨w, t, by simp, by simpa [width_reverse] using hb.2⟩, hih⟩
    · simp only [go, ite_eq_right hb]
      exact ih (w :: row)

theorem rows_greedy (cols : Nat) (ws : List Nat) : Greedy cols (rows cols ws) :=
  go_greedy cols ws []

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

theorem pages_flatten (cols perPage : Nat) (ws : List Nat) :
    ((pages cols perPage ws).flatten).flatten = ws := by
  simp [pages, chunks_flatten, rows_flatten]

theorem pages_fit (cols perPage : Nat) (ws : List Nat) (hw : ∀ w ∈ ws, w ≤ cols)
    (hp : 0 < perPage) :
    ∀ p ∈ pages cols perPage ws, 0 < p.length ∧ p.length ≤ perPage ∧
      ∀ r ∈ p, width r ≤ cols := by
  intro p hmem
  obtain ⟨h0, h1⟩ := chunks_size perPage _ hp p hmem
  refine ⟨h0, h1, fun r hr => rows_fit cols ws hw r ?_⟩
  rw [← chunks_flatten perPage (rows cols ws)]
  exact List.mem_flatten.mpr ⟨p, hmem, hr⟩

end Wrap
