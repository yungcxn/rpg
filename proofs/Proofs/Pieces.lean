/-! skilltree.add_heart_piece and add_vessel_piece: `per` pieces make one step of the value, the
value stops at `cap`. Heart: step 20 hp (a heart), cap 160, start 60; the vessel (stamina and
mana): step 10, cap 145, start 25. Both over unbounded counts of pieces. -/

namespace Pieces

structure P where
  value : Nat
  pieces : Nat
  deriving Repr, DecidableEq

def add (per step cap : Nat) (s : P) : P :=
  if s.pieces + 1 < per then { s with pieces := s.pieces + 1 }
  else { value := min (s.value + step) cap, pieces := 0 }

def addN (per step cap : Nat) (s : P) : Nat → P
  | 0 => s
  | n + 1 => addN per step cap (add per step cap s) n

def Ok (per cap : Nat) (lo : Nat) (s : P) : Prop :=
  s.pieces < per ∧ lo ≤ s.value ∧ s.value ≤ cap

theorem add_ok (per step cap lo : Nat) (s : P) (h : Ok per cap lo s) (hp : 0 < per) :
    Ok per cap lo (add per step cap s) ∧ s.value ≤ (add per step cap s).value := by
  obtain ⟨h1, h2, h3⟩ := h
  unfold add; split <;> simp_all [Ok] <;> omega

theorem addN_ok (per step cap lo : Nat) (s : P) (h : Ok per cap lo s) (hp : 0 < per) (n : Nat) :
    Ok per cap lo (addN per step cap s n) ∧ s.value ≤ (addN per step cap s n).value := by
  induction n generalizing s with
  | zero => exact ⟨h, Nat.le_refl _⟩
  | succ n ih =>
    obtain ⟨a, b⟩ := add_ok per step cap lo s h hp
    obtain ⟨c, d⟩ := ih _ a
    exact ⟨c, Nat.le_trans b d⟩

theorem addN_snoc (per step cap : Nat) (s : P) (n : Nat) :
    addN per step cap s (n + 1) = add per step cap (addN per step cap s n) := by
  induction n generalizing s with
  | zero => rfl
  | succ n ih => exact ih _

theorem addN_partial (per step cap : Nat) (v k : Nat) (hk : k < per) :
    addN per step cap ⟨v, 0⟩ k = ⟨v, k⟩ := by
  induction k with
  | zero => rfl
  | succ k ih =>
    rw [addN_snoc, ih (by omega)]
    simp only [add]
    rw [ite_eq_left (by omega)]

/-- `per` pieces from an empty set make exactly one step, capped -/
theorem per_pieces_one_step (per step cap v : Nat) (hp : 0 < per) :
    addN per step cap ⟨v, 0⟩ per = ⟨min (v + step) cap, 0⟩ := by
  obtain ⟨k, rfl⟩ : ∃ k, per = k + 1 := ⟨per - 1, by omega⟩
  rw [addN_snoc, addN_partial _ _ _ _ k (by omega)]
  simp only [add]
  rw [ite_eq_right (by omega)]

/-- the u8 and u16 fields never overflow: a step on top of a value within the cap fits -/
theorem no_overflow (step cap bits v : Nat) (h : v ≤ cap) (hc : cap + step < 2 ^ bits) :
    v + step < 2 ^ bits := by omega

/-- the hearts: 60 hp at the start, 20 a heart, 160 at most, always whole hearts -/
theorem heart_whole (n : Nat) :
    (addN 4 20 160 ⟨60, 0⟩ n).value % 20 = 0 ∧ 60 ≤ (addN 4 20 160 ⟨60, 0⟩ n).value ∧
    (addN 4 20 160 ⟨60, 0⟩ n).value ≤ 160 := by
  suffices ∀ s : P, s.value % 20 = 0 → Ok 4 160 60 s → ∀ n,
      (addN 4 20 160 s n).value % 20 = 0 ∧ Ok 4 160 60 (addN 4 20 160 s n) by
    have := this ⟨60, 0⟩ (by rfl) (by simp [Ok]) n
    obtain ⟨a, _, b, c⟩ := this
    exact ⟨a, b, c⟩
  intro s he ho n
  induction n generalizing s with
  | zero => exact ⟨he, ho⟩
  | succ n ih =>
    apply ih
    · obtain ⟨_, _, _⟩ := ho
      unfold add; split <;> simp_all <;> omega
    · exact (add_ok 4 20 160 60 s ho (by omega)).1

/-- the vessels: 25 at the start, 10 a vessel, 145 at most, always 5 past a multiple of 10 -/
theorem vessel_steps (n : Nat) :
    (addN 4 10 145 ⟨25, 0⟩ n).value % 10 = 5 ∧ 25 ≤ (addN 4 10 145 ⟨25, 0⟩ n).value ∧
    (addN 4 10 145 ⟨25, 0⟩ n).value ≤ 145 := by
  suffices ∀ s : P, s.value % 10 = 5 → Ok 4 145 25 s → ∀ n,
      (addN 4 10 145 s n).value % 10 = 5 ∧ Ok 4 145 25 (addN 4 10 145 s n) by
    have := this ⟨25, 0⟩ (by rfl) (by simp [Ok]) n
    obtain ⟨a, _, b, c⟩ := this
    exact ⟨a, b, c⟩
  intro s he ho n
  induction n generalizing s with
  | zero => exact ⟨he, ho⟩
  | succ n ih =>
    apply ih
    · obtain ⟨_, _, _⟩ := ho
      unfold add; split <;> simp_all <;> omega
    · exact (add_ok 4 10 145 25 s ho (by omega)).1

end Pieces
