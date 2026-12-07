/-! the crab's roll over any gap ahead (src/game/machines/robots/Knock.zig): a tick moves whole pixels,
the speed or what is left of the gap, and the roll is stopped on the tick the gap is under one
step. Over every speed and gap: it never passes the blocker, it ends flush, it travels
min (ticks * speed) gap, the stop comes on tick gap / speed and every tick after moves nothing
(so a roll slams once). -/

namespace Roll

def step (speed gap : Int) : Int × Bool :=
  (min speed (max gap 0), decide (gap < speed))

/-- the whole travel of n ticks from a gap: the pixels moved and the gap left -/
def run (speed : Int) : Nat → Int → Int × Int
  | 0, g => (0, g)
  | n + 1, g =>
    let m := (step speed g).1
    let r := run speed n (g - m)
    (m + r.1, r.2)

theorem step_le_speed (s g : Int) : (step s g).1 ≤ s := by simp [step]; omega

theorem step_nonneg (s g : Int) (hs : 0 ≤ s) : 0 ≤ (step s g).1 := by simp [step]; omega

theorem step_le_gap (s g : Int) (hg : 0 ≤ g) : (step s g).1 ≤ g := by simp [step]; omega

theorem step_stopped (s g : Int) : (step s g).2 = true ↔ g < s := by simp [step]

theorem step_whole (s g : Int) (hs : 0 < s) (hg : 0 ≤ g) (h : s ≤ g) : (step s g).1 = s := by
  simp [step]; omega

theorem step_flush (s g : Int) (hg : 0 ≤ g) (h : g < s) : (step s g).1 = g := by
  simp [step]; omega

theorem run_total (s : Int) (hs : 0 < s) :
    ∀ (n : Nat) (g : Int), 0 ≤ g → (run s n g).1 = min (n * s) g := by
  intro n
  induction n with
  | zero => intro g hg; simp [run]; omega
  | succ n ih =>
    intro g hg
    have hrest := ih (g - (step s g).1) (by have := step_le_gap s g hg; omega)
    have hn : (0 : Int) ≤ n * s := Int.mul_nonneg (by omega) (by omega)
    have hsucc : ((n + 1 : Nat) : Int) * s = n * s + s := by
      push_cast; rw [Int.add_mul, Int.one_mul]
    simp only [run]
    rw [hrest, hsucc]
    simp [step] at *
    omega

theorem run_left (s : Int) (hs : 0 < s) :
    ∀ (n : Nat) (g : Int), 0 ≤ g → (run s n g).2 = g - min (n * s) g := by
  intro n
  induction n with
  | zero => intro g hg; simp [run]; omega
  | succ n ih =>
    intro g hg
    have hrest := ih (g - (step s g).1) (by have := step_le_gap s g hg; omega)
    have hn : (0 : Int) ≤ n * s := Int.mul_nonneg (by omega) (by omega)
    have hsucc : ((n + 1 : Nat) : Int) * s = n * s + s := by
      push_cast; rw [Int.add_mul, Int.one_mul]
    simp only [run]
    rw [hrest, hsucc]
    simp [step] at *
    omega

/-- it never passes the blocker, and never moves more than a step a tick -/
theorem run_never_through (s : Int) (hs : 0 < s) (n : Nat) (g : Int) (hg : 0 ≤ g) :
    (run s n g).1 ≤ g ∧ (run s n g).1 ≤ n * s := by
  rw [run_total s hs n g hg]; omega

/-- a long enough roll ends flush: the whole gap is travelled and none is left -/
theorem run_flush (s : Int) (hs : 0 < s) (n : Nat) (g : Int) (hg : 0 ≤ g) (h : g ≤ n * s) :
    (run s n g).1 = g ∧ (run s n g).2 = 0 := by
  rw [run_total s hs n g hg, run_left s hs n g hg]; omega

/-- the gap left after k ticks -/
def gapAt (s : Int) (k : Nat) (g : Int) : Int := (run s k g).2

/-- the tick that stops the roll is exactly tick gap / speed: stopped there, moving on before -/
theorem stop_tick (s : Int) (hs : 0 < s) (k : Nat) (g : Int) (hg : 0 ≤ g) :
    (step s (gapAt s k g)).2 = true ↔ g / s ≤ k := by
  unfold gapAt
  rw [run_left s hs k g hg, step_stopped]
  have hn : (0 : Int) ≤ k * s := Int.mul_nonneg (by omega) (by omega)
  constructor
  · intro h
    by_cases hk : (k : Int) * s ≤ g
    · have : g < (k + 1) * s := by rw [Int.add_mul, Int.one_mul]; omega
      exact Int.lt_add_one_iff.mp ((Int.ediv_lt_iff_lt_mul hs).mpr this)
    · have : g < k * s := by omega
      have := (Int.ediv_lt_iff_lt_mul hs).mpr this
      omega
  · intro h
    have h1 : g < (k + 1) * s := (Int.ediv_lt_iff_lt_mul hs).mp (by omega)
    rw [Int.add_mul, Int.one_mul] at h1
    omega

/-- after the stop tick the gap is zero, so every later tick moves nothing: one slam -/
theorem after_stop_still (s : Int) (hs : 0 < s) (k : Nat) (g : Int) (hg : 0 ≤ g)
    (h : g / s + 1 ≤ k) : gapAt s k g = 0 ∧ (step s (gapAt s k g)).1 = 0 := by
  have hk : g ≤ k * s := by
    have := (Int.ediv_lt_iff_lt_mul hs).mp (show g / s < k by omega)
    omega
  unfold gapAt
  rw [run_left s hs k g hg]
  have hz : g - min ((k : Int) * s) g = 0 := by omega
  rw [hz]
  simp [step]
  omega

end Roll
