/-!
text placement (src/game/ui/text/fit.zig Space.x_at, y_at, across, Stack): a text's drawn px are an
extent (left, right, top, bottom, right and bottom exclusive) read from the font; the box is
`w` wide and `h` high with a margin of `edge` px; every theorem holds for any box, margin and
extent. Integer model: zig's i32 never wraps on the px sizes of a box (tests/vectors.zig
replays values up to 2^20). `/ 2` on Int is the floor for a positive divisor, like @divFloor.
What the model leaves to the zig side: the extent itself (read from the font sheet, finite,
checked at comptime) and an empty extent, which x_of, y_of and Stack.push special case.
-/
namespace Fit

set_option linter.unusedSimpArgs false

structure Ext where
  l : Int
  r : Int
  t : Int
  b : Int
  deriving DecidableEq

def Ext.w (e : Ext) : Int := e.r - e.l
def Ext.h (e : Ext) : Int := e.b - e.t

inductive Align
  | left
  | center
  | right
  deriving DecidableEq

def xAt (w edge : Int) : Align → Ext → Int
  | .left, e => edge - e.l
  | .center, e => (w - e.w) / 2 - e.l
  | .right, e => w - edge - e.r

def yAt (h : Int) (e : Ext) : Int := (h - e.h) / 2 - e.t

def across (w edge x : Int) (e : Ext) : Prop := edge ≤ x + e.l ∧ x + e.r ≤ w - edge

instance (w edge x : Int) (e : Ext) : Decidable (across w edge x e) := by
  unfold across; infer_instance

/-- the px between the drawn px and the box edge, left and right -/
def gapL (x : Int) (e : Ext) : Int := x + e.l
def gapR (w x : Int) (e : Ext) : Int := w - (x + e.r)

/-- require accepts a row exactly when the drawn width plus both margins fits the box, and
that holds for every alignment: the placement never loses a fitting text -/
theorem across_iff (w edge : Int) (how : Align) (e : Ext) :
    across w edge (xAt w edge how e) e ↔ e.w + 2 * edge ≤ w := by
  cases how <;> simp only [across, xAt, Ext.w] <;> omega

/-- a text that fits has at least the margin on both sides, for every alignment -/
theorem margins (w edge : Int) (how : Align) (e : Ext) (hf : e.w + 2 * edge ≤ w) :
    edge ≤ gapL (xAt w edge how e) e ∧ edge ≤ gapR w (xAt w edge how e) e := by
  have := (across_iff w edge how e).2 hf
  unfold across at this
  unfold gapL gapR
  omega

theorem left_gap (w edge : Int) (e : Ext) : gapL (xAt w edge .left e) e = edge := by
  simp only [gapL, xAt]; omega

theorem right_gap (w edge : Int) (e : Ext) : gapR w (xAt w edge .right e) e = edge := by
  simp only [gapR, xAt]; omega

/-- center: the left gap is the floor of half the slack, the right gap the ceiling; an odd
slack puts the spare px on the right, so the text sits half a px left of the true middle -/
theorem center_floor (w edge : Int) (e : Ext) :
    gapL (xAt w edge .center e) e = (w - e.w) / 2 := by
  simp only [gapL, xAt]; omega

theorem center_ceil (w edge : Int) (e : Ext) :
    gapR w (xAt w edge .center e) e = (w - e.w + 1) / 2 := by
  simp only [gapR, xAt, Ext.w]; omega

theorem center_within_one (w edge : Int) (e : Ext) :
    gapR w (xAt w edge .center e) e - gapL (xAt w edge .center e) e = (w - e.w) % 2 := by
  simp only [gapR, gapL, xAt, Ext.w]; omega

theorem center_even (w edge : Int) (e : Ext) (h : (w - e.w) % 2 = 0) :
    gapL (xAt w edge .center e) e = gapR w (xAt w edge .center e) e := by
  have := center_within_one w edge e
  omega

/-- the vertical axis is the horizontal center with the box height -/
theorem yAt_is_center (h : Int) (e : Ext) : yAt h e = xAt h 0 .center ⟨e.t, e.b, e.l, e.r⟩ := by
  simp only [yAt, xAt, Ext.h, Ext.w]

/-- fits_at on a single block: the drawn rows lie within the box with the margin on top and
bottom exactly when the height plus both margins fits; y_of then loses nothing -/
theorem y_iff (h edge : Int) (e : Ext) :
    (edge ≤ yAt h e + e.t ∧ yAt h e + e.b ≤ h - edge) ↔ e.h + 2 * edge ≤ h := by
  simp only [yAt, Ext.h]; omega

theorem y_center (h : Int) (e : Ext) :
    (h - (yAt h e + e.b)) - (yAt h e + e.t) = (h - e.h) % 2 := by
  simp only [yAt, Ext.h]; omega

/-- a row stack, as Stack.push and Stack.done run it: rows top to bottom `line` px apart,
each placed by its own extent, `none` a blank row -/
structure Acc where
  above : Option Ext := none
  idx : Int := 0
  whole : Option Ext := none
  ok : Bool := true

def Ext.shift (e : Ext) (d : Int) : Ext := ⟨e.l, e.r, e.t + d, e.b + d⟩

def Ext.join (a b : Ext) : Ext := ⟨min a.l b.l, max a.r b.r, min a.t b.t, max a.b b.b⟩

def joinOpt : Option Ext → Ext → Option Ext
  | none, e => some e
  | some a, e => some (a.join e)

def apart (above : Option Ext) (p : Ext) : Bool :=
  match above with
  | none => true
  | some a => decide (a.b ≤ p.t)

def push (w edge line : Int) (how : Align) (s : Acc) : Option Ext → Acc
  | none => { s with above := none, idx := s.idx + 1 }
  | some e =>
    let p := e.shift (s.idx * line)
    { above := some p, idx := s.idx + 1, whole := joinOpt s.whole p,
      ok := s.ok && decide (across w edge (xAt w edge how e) e) && apart s.above p }

def run (w edge line : Int) (how : Align) : Acc → List (Option Ext) → Acc
  | s, [] => s
  | s, o :: rest => run w edge line how (push w edge line how s o) rest

def wholeH : Option Ext → Int
  | none => 0
  | some e => e.h

def stackFits (w h edge line : Int) (how : Align) (rows : List (Option Ext)) : Bool :=
  let s := run w edge line how {} rows
  s.ok && decide (h = 0 ∨ wholeH s.whole + 2 * edge ≤ h)


/-- the rows the stack accepts, row by row: each row lies within the box with the margin, and
no row overlaps the nearest non blank row above it; they may touch (a descender's shadow on
the next row's cap at line 10, the user's pick); a blank row ends the check, as in zig -/
def Good (w edge line : Int) (how : Align) : Option Ext → Int → List (Option Ext) → Prop
  | _, _, [] => True
  | _, i, none :: rest => Good w edge line how none (i + 1) rest
  | a, i, some e :: rest =>
    across w edge (xAt w edge how e) e ∧ apart a (e.shift (i * line)) = true ∧
      Good w edge line how (some (e.shift (i * line))) (i + 1) rest

theorem run_ok (w edge line : Int) (how : Align) (rows : List (Option Ext)) :
    ∀ s : Acc, (run w edge line how s rows).ok = true ↔
      s.ok = true ∧ Good w edge line how s.above s.idx rows := by
  induction rows with
  | nil => intro s; simp [run, Good]
  | cons o rest ih =>
    intro s
    cases o with
    | none => simp only [run, push, Good]; rw [ih]
    | some e =>
      simp only [run, push, Good]
      rw [ih]
      simp only [Bool.and_eq_true, decide_eq_true_eq, and_assoc]

/-- the bottom px of the placed row before index `k`, or the one above the whole list -/
def prevBottom (a : Option Ext) (i line : Int) (rows : List (Option Ext)) : Nat → Option Int
  | 0 => a.map (·.b)
  | k + 1 => (rows[k]?).bind fun o => o.map fun e => e.b + (i + k) * line

theorem shift_b (e : Ext) (d : Int) : (e.shift d).b = e.b + d := rfl
theorem shift_t (e : Ext) (d : Int) : (e.shift d).t = e.t + d := rfl

/-- Good, by row index: every row across, and every row's top at least one px under the
bottom of the row right before it (when that one is not blank) -/
theorem good_iff (w edge line : Int) (how : Align) (rows : List (Option Ext)) :
    ∀ (a : Option Ext) (i : Int), Good w edge line how a i rows ↔
      ∀ (k : Nat) (e : Ext), rows[k]? = some (some e) →
        across w edge (xAt w edge how e) e ∧
        ∀ p, prevBottom a i line rows k = some p → p ≤ e.t + (i + k) * line := by
  induction rows with
  | nil => intro a i; simp [Good]
  | cons o rest ih =>
    intro a i
    cases o with
    | none =>
      simp only [Good]; rw [ih]
      constructor
      · intro h k e hk
        cases k with
        | zero => simp at hk
        | succ k =>
          obtain ⟨h1, h2⟩ := h k e (by simpa using hk)
          refine ⟨h1, fun p hp => ?_⟩
          cases k with
          | zero => simp [prevBottom] at hp
          | succ k =>
            have := h2 p (by simpa [prevBottom, Int.add_assoc, Int.add_comm 1] using hp)
            simp only [Int.natCast_add, Int.natCast_one] at *
            have e1 : (i + 1 + (↑k + 1)) = i + (↑k + 1 + 1) := by omega
            rw [e1] at this; exact this
      · intro h k e hk
        obtain ⟨h1, h2⟩ := h (k + 1) e (by simpa using hk)
        refine ⟨h1, fun p hp => ?_⟩
        cases k with
        | zero => simp [prevBottom] at hp
        | succ k =>
          have := h2 p (by simpa [prevBottom, Int.add_assoc, Int.add_comm 1] using hp)
          simp only [Int.natCast_add, Int.natCast_one] at *
          have e1 : (i + 1 + (↑k + 1)) = i + (↑k + 1 + 1) := by omega
          rw [← e1] at this; exact this
    | some e =>
      simp only [Good]; rw [ih]
      have key : ∀ (k : Nat) (p : Int),
          prevBottom (some (e.shift (i * line))) (i + 1) line rest k = some p →
          prevBottom a i line (some e :: rest) (k + 1) = some p := by
        intro k p hp
        cases k with
        | zero =>
          simp [prevBottom, shift_b] at hp ⊢; omega
        | succ k =>
          simp only [prevBottom] at hp ⊢
          simp only [List.getElem?_cons_succ]
          have e1 : (i + 1 + (↑k : Int)) = i + ((k + 1 : Nat) : Int) := by omega
          rw [e1] at hp; exact hp
      have key2 : ∀ (k : Nat) (p : Int),
          prevBottom a i line (some e :: rest) (k + 2) = some p →
          prevBottom (some (e.shift (i * line))) (i + 1) line rest (k + 1) = some p := by
        intro k p hp
        simp only [prevBottom, List.getElem?_cons_succ] at hp ⊢
        have e1 : (i + 1 + (↑k : Int)) = i + ((k + 1 : Nat) : Int) := by omega
        rw [e1]; exact hp
      constructor
      · rintro ⟨h1, h2, h3⟩ k e' hk
        cases k with
        | zero =>
          simp at hk; subst hk
          refine ⟨h1, fun q hq => ?_⟩
          cases a with
          | none => simp [prevBottom] at hq
          | some a' =>
            simp [prevBottom] at hq; subst hq
            simp [apart, shift_t] at h2
            simp only [Int.natCast_zero, Int.add_zero]; exact of_decide_eq_true h2
        | succ k =>
          obtain ⟨g1, g2⟩ := h3 k e' (by simpa using hk)
          refine ⟨g1, fun q hq => ?_⟩
          cases k with
          | zero =>
            simp [prevBottom] at hq; subst hq
            have := g2 (e.b + i * line) (by simp [prevBottom, shift_b])
            simp only [Int.natCast_add, Int.natCast_one] at *
            simp only [Int.add_mul, Int.one_mul, Int.zero_add, Int.add_zero, Int.zero_mul] at *
            omega
          | succ k =>
            have := g2 q (key2 k q hq)
            simp only [Int.natCast_add, Int.natCast_one] at *
            have e1 : (i + 1 + (↑k + 1)) = i + (↑k + 1 + 1) := by omega
            rw [e1] at this; exact this
      · intro h
        obtain ⟨h1, h2⟩ := h 0 e (by simp)
        refine ⟨h1, ?_, fun k e' hk => ?_⟩
        · cases a with
          | none => simp [apart]
          | some a' =>
            have := h2 a'.b (by simp [prevBottom])
            simp [apart, shift_t]; exact decide_eq_true (by simpa using this)
        · obtain ⟨g1, g2⟩ := h (k + 1) e' (by simpa using hk)
          refine ⟨g1, fun q hq => ?_⟩
          cases k with
          | zero =>
            simp [prevBottom, shift_b] at hq; subst hq
            have := g2 (e.b + (i + 0) * line) (by simp [prevBottom])
            simp only [Int.natCast_add, Int.natCast_one, Int.natCast_zero] at *
            simp only [Int.add_mul, Int.one_mul, Int.zero_add, Int.add_zero, Int.zero_mul] at *
            omega
          | succ k =>
            have := g2 q (key _ q hq)
            simp only [Int.natCast_add, Int.natCast_one] at *
            have e1 : (i + 1 + (↑k + 1)) = i + (↑k + 1 + 1) := by omega
            rw [← e1] at this; exact this

theorem whole_mono (w edge line : Int) (how : Align) (rows : List (Option Ext)) :
    ∀ (s : Acc) (w0 : Ext), s.whole = some w0 →
      ∃ big, (run w edge line how s rows).whole = some big ∧ big.t ≤ w0.t ∧ w0.b ≤ big.b := by
  induction rows with
  | nil => intro s w0 h; exact ⟨w0, by simpa [run] using h, Int.le_refl _, Int.le_refl _⟩
  | cons o rest ih =>
    intro s w0 h
    cases o with
    | none => simpa [run, push] using ih _ w0 (by simpa [push] using h)
    | some e =>
      obtain ⟨big, hb, h1, h2⟩ := ih (push w edge line how s (some e))
        (w0.join (e.shift (s.idx * line))) (by simp [push, joinOpt, h])
      exact ⟨big, by simpa [run] using hb, by simp [Ext.join] at h1; omega,
        by simp [Ext.join] at h2; omega⟩

/-- every placed row lies inside the whole the stack measured -/
theorem whole_cover (w edge line : Int) (how : Align) (rows : List (Option Ext)) :
    ∀ (s : Acc) (k : Nat) (e : Ext), rows[k]? = some (some e) →
      ∃ big, (run w edge line how s rows).whole = some big ∧
        big.t ≤ e.t + (s.idx + k) * line ∧ e.b + (s.idx + k) * line ≤ big.b := by
  induction rows with
  | nil => intro s k e h; simp at h
  | cons o rest ih =>
    intro s k e h
    cases k with
    | zero =>
      simp at h; subst h
      have hw : (push w edge line how s (some e)).whole =
          some (match s.whole with
            | none => e.shift (s.idx * line)
            | some a => a.join (e.shift (s.idx * line))) := by
        cases hs : s.whole <;> simp [push, joinOpt, hs]
      obtain ⟨big, hb, h1, h2⟩ := whole_mono w edge line how rest _ _ hw
      refine ⟨big, by simpa [run] using hb, ?_, ?_⟩
      · cases hs : s.whole <;> simp [hs, Ext.shift, Ext.join] at h1 ⊢ <;> omega
      · cases hs : s.whole <;> simp [hs, Ext.shift, Ext.join] at h2 ⊢ <;> omega
    | succ k =>
      have hk : rest[k]? = some (some e) := by simpa using h
      cases o with
      | none =>
        obtain ⟨big, hb, h1, h2⟩ := ih (push w edge line how s none) k e hk
        refine ⟨big, by simpa [run] using hb, ?_, ?_⟩ <;>
          simp only [push, Int.natCast_add, Int.natCast_one] at h1 h2 ⊢ <;>
          simp only [Int.add_mul, Int.one_mul] at h1 h2 ⊢ <;> omega
      | some f =>
        obtain ⟨big, hb, h1, h2⟩ := ih (push w edge line how s (some f)) k e hk
        refine ⟨big, by simpa [run] using hb, ?_, ?_⟩ <;>
          simp only [push, Int.natCast_add, Int.natCast_one] at h1 h2 ⊢ <;>
          simp only [Int.add_mul, Int.one_mul] at h1 h2 ⊢ <;> omega

/-- require accepts a stack of rows exactly when every row is across with the margin, no
row overlaps the one right above it and the whole block's height plus both margins fits -/
theorem stack_fits_iff (w h edge line : Int) (how : Align) (rows : List (Option Ext)) :
    stackFits w h edge line how rows = true ↔
      (∀ (k : Nat) (e : Ext), rows[k]? = some (some e) →
        across w edge (xAt w edge how e) e ∧
        ∀ p, prevBottom none 0 line rows k = some p → p ≤ e.t + (0 + k) * line) ∧
      (h = 0 ∨ wholeH (run w edge line how {} rows).whole + 2 * edge ≤ h) := by
  have hr := run_ok w edge line how rows {}
  have hg := good_iff w edge line how rows none 0
  simp only [stackFits, Bool.and_eq_true, decide_eq_true_eq]
  constructor
  · rintro ⟨h1, h2⟩
    exact ⟨hg.1 (hr.1 h1).2, h2⟩
  · rintro ⟨h1, h2⟩
    exact ⟨hr.2 ⟨rfl, hg.2 h1⟩, h2⟩

/-- an accepted stack, drawn at y_of of its whole block, has the margin on top and bottom
for every row it holds (when the box has a height) -/
theorem stack_inside_vertically (w h edge line : Int) (how : Align) (rows : List (Option Ext))
    (hf : stackFits w h edge line how rows = true) (hh : h ≠ 0) (k : Nat) (e : Ext)
    (hk : rows[k]? = some (some e)) :
    ∃ big, (run w edge line how {} rows).whole = some big ∧
      edge ≤ yAt h big + (e.t + (0 + k) * line) ∧
      (e.b + (0 + k) * line) + yAt h big ≤ h - edge := by
  obtain ⟨big, hb, h1, h2⟩ := whole_cover w edge line how rows {} k e hk
  have hfit := ((stack_fits_iff w h edge line how rows).1 hf).2
  rw [hb] at hfit
  have := (y_iff h edge big).2 (by simp [wholeH] at hfit; omega)
  refine ⟨big, hb, ?_, ?_⟩ <;> simp only [Acc.idx] at h1 h2 <;> omega

end Fit
