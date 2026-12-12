/-!
flat_rect (src/game/art/base/measure.zig runs_around): from a seed px, the run of the seed's color along
its row and along its column, the rect is the two runs' bounding box. Over any line of px
(`f : Nat → Nat`, the colors) the walks find the maximal run of the seed's color around the
seed. What the zig search assumes, and the theorems say so: (1) the line holds a px of
another color after the seed (`hstop`), else the walk reads on past the plate (past the
cell, then past the atlas: a comptime error, never a wrong answer); (2) the rect is the
cross of two runs, not a maximal rectangle: it is the plate exactly when the plate is a
solid rectangle (`run_of_interval` on both axes), an L shape or a hole off the cross lines
is not seen.
-/
namespace Flat

/-- the walk down from the seed: the first px before the run (0 at the line's start) -/
def runStart (f : Nat → Nat) (c : Nat) : Nat → Nat
  | 0 => 0
  | i + 1 => if f i = c then runStart f c i else i + 1

/-- the walk up from the seed, `fuel` steps at most: the first px after the run -/
def runEnd (f : Nat → Nat) (c : Nat) : Nat → Nat → Nat
  | i, 0 => i
  | i, fuel + 1 => if f i = c then runEnd f c (i + 1) fuel else i

theorem runStart_spec (f : Nat → Nat) (c : Nat) (i : Nat) :
    (∀ m, runStart f c i ≤ m → m < i → f m = c) ∧
    (runStart f c i = 0 ∨ f (runStart f c i - 1) ≠ c) := by
  induction i with
  | zero => simp [runStart]
  | succ i ih =>
    by_cases hi : f i = c
    · simp only [runStart, hi, ite_true]
      refine ⟨fun m h1 h2 => ?_, ih.2⟩
      by_cases hm : m < i
      · exact ih.1 m h1 hm
      · have : m = i := by omega
        subst this; exact hi
    · simp only [runStart, ite_eq_right hi]
      refine ⟨fun m h1 h2 => by omega, Or.inr (by simpa using hi)⟩

theorem runStart_le (f : Nat → Nat) (c i : Nat) : runStart f c i ≤ i := by
  induction i with
  | zero => simp [runStart]
  | succ i ih => simp only [runStart]; split <;> omega

theorem runEnd_spec (f : Nat → Nat) (c : Nat) (fuel : Nat) :
    ∀ (i k : Nat), i ≤ k → f k ≠ c → k < i + fuel →
      i ≤ runEnd f c i fuel ∧ (∀ m, i ≤ m → m < runEnd f c i fuel → f m = c) ∧
      f (runEnd f c i fuel) ≠ c := by
  induction fuel with
  | zero => intro i k h1 h2 h3; omega
  | succ fuel ih =>
    intro i k h1 h2 h3
    by_cases hi : f i = c
    · have hk : i + 1 ≤ k := by
        rcases Nat.lt_or_ge i k with h | h
        · omega
        · have : k = i := by omega
          subst this; exact absurd hi h2
      obtain ⟨g1, g2, g3⟩ := ih (i + 1) k hk h2 (by omega)
      simp only [runEnd, hi, ite_true]
      refine ⟨by omega, fun m hm1 hm2 => ?_, g3⟩
      by_cases hm : m = i
      · subst hm; exact hi
      · exact g2 m (by omega) hm2
    · simp only [runEnd, ite_eq_right hi]
      exact ⟨Nat.le_refl _, fun m h1 h2 => by omega, hi⟩

/-- the walk down finds the maximal run: seed side included, nothing longer has one color -/
theorem start_maximal (f : Nat → Nat) (c s : Nat) (hs : f s = c) :
    runStart f c s ≤ s ∧ (∀ m, runStart f c s ≤ m → m ≤ s → f m = c) ∧
    (∀ a', a' ≤ s → (∀ m, a' ≤ m → m ≤ s → f m = c) → runStart f c s ≤ a') := by
  have ⟨h1, h2⟩ := runStart_spec f c s
  refine ⟨runStart_le f c s, fun m a b => ?_, fun a' ha h => ?_⟩
  · by_cases hm : m < s
    · exact h1 m a hm
    · have : m = s := by omega
      subst this; exact hs
  · rcases h2 with h2 | h2
    · omega
    · by_cases hlt : a' < runStart f c s
      · exact absurd (h (runStart f c s - 1) (by omega) (by have := runStart_le f c s; omega)) h2
      · omega

/-- the walk up (from the seed + 1) finds the maximal run, given a px of another color after
the seed within `fuel` px -/
theorem end_maximal (f : Nat → Nat) (c s fuel k : Nat) (hk : s + 1 ≤ k) (hne : f k ≠ c)
    (hf : k < s + 1 + fuel) :
    s + 1 ≤ runEnd f c (s + 1) fuel ∧
    (∀ m, s + 1 ≤ m → m < runEnd f c (s + 1) fuel → f m = c) ∧
    (∀ b', (∀ m, s + 1 ≤ m → m < b' → f m = c) → b' ≤ runEnd f c (s + 1) fuel) := by
  obtain ⟨g1, g2, g3⟩ := runEnd_spec f c fuel (s + 1) k hk hne hf
  refine ⟨g1, g2, fun b' h => ?_⟩
  by_cases hlt : runEnd f c (s + 1) fuel < b'
  · exact absurd (h _ g1 hlt) g3
  · omega

/-- a plate that is exactly the interval [a0, b0) on the line, seed inside: the walks give
exactly the interval -/
theorem run_of_interval (f : Nat → Nat) (c a0 b0 s fuel : Nat) (ha : a0 ≤ s) (hb : s < b0)
    (hin : ∀ m, f m = c ↔ a0 ≤ m ∧ m < b0) (hfuel : b0 < s + 1 + fuel) :
    runStart f c s = a0 ∧ runEnd f c (s + 1) fuel = b0 := by
  have hs : f s = c := (hin s).2 ⟨ha, hb⟩
  obtain ⟨s1, s2, s3⟩ := start_maximal f c s hs
  have := s3 a0 ha (fun m h1 h2 => (hin m).2 ⟨h1, by omega⟩)
  have h4 : a0 ≤ runStart f c s := by
    have := (hin (runStart f c s)).1 (s2 _ (Nat.le_refl _) s1)
    omega
  have hne : f b0 ≠ c := fun h => by have := ((hin b0).1 h).2; omega
  obtain ⟨e1, e2, e3⟩ := end_maximal f c s fuel b0 (by omega) hne hfuel
  have h5 := e3 b0 (fun m h1 h2 => (hin m).2 ⟨by omega, h2⟩)
  have h6 : runEnd f c (s + 1) fuel ≤ b0 := by
    by_cases hlt : b0 < runEnd f c (s + 1) fuel
    · exact absurd (e2 b0 (by omega) hlt) hne
    · omega
  exact ⟨by omega, by omega⟩

end Flat
