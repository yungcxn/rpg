/-! the player's health in half hearts (src/game/health.zig): a hit takes away saturating,
a death is a hit that leaves nothing and the respawn refills to full, healing stops at full. -/

namespace Health

def hit (health damage : Nat) : Nat × Bool :=
  let left := health - damage
  (left, left == 0)

/-- what the game holds after a hit: the respawn refill on a death -/
def after (full health damage : Nat) : Nat :=
  let (left, died) := hit health damage
  if died then full else left

def heal (health amount full : Nat) : Nat := min full (health + amount)

theorem hit_never_up (h d : Nat) : (hit h d).1 ≤ h := by simp [hit]

theorem hit_exact (h d : Nat) (_hd : d ≤ h) : (hit h d).1 = h - d := rfl

theorem hit_saturates (h d : Nat) (hd : h ≤ d) : (hit h d).1 = 0 := by simp [hit]; omega

theorem died_iff (h d : Nat) : (hit h d).2 = true ↔ h ≤ d := by simp [hit]; omega

/-- a hit on a living player leaves one or more half hearts, never above full: never at
zero, so the death fires once per drop to zero -/
theorem after_pos (full h d : Nat) (hf : 0 < full) : 0 < after full h d := by
  unfold after hit; simp only []; split <;> simp_all <;> omega

theorem after_le_full (full h d : Nat) (hh : h ≤ full) : after full h d ≤ full := by
  unfold after hit; simp only []; split <;> simp_all <;> omega

/-- a zero damage hit on a living player never kills -/
theorem no_death_without_damage (h : Nat) (hh : 0 < h) : (hit h 0).2 = false := by
  simp [hit]; omega

theorem heal_le_full (h a full : Nat) : heal h a full ≤ full := by simp only [heal]; omega

theorem heal_up (h a full : Nat) (hh : h ≤ full) : h ≤ heal h a full := by simp [heal]; omega

theorem heal_exact (h a full : Nat) (ha : h + a ≤ full) : heal h a full = h + a := by
  simp [heal]; omega

/-- the stamina bar's middle pieces: 8 per hundred stamina, so one vessel (25) adds two -/
def barMiddles (stamina_max : Nat) : Nat := stamina_max * 8 / 100

theorem bar_vessel_adds_two (m : Nat) (h : m % 25 = 0) :
    barMiddles (m + 25) = barMiddles m + 2 := by unfold barMiddles; omega

theorem bar_mono (m n : Nat) (h : m ≤ n) : barMiddles m ≤ barMiddles n := by
  unfold barMiddles; omega

theorem bar_start : barMiddles 100 = 8 := by decide

/-- a heal at any full of the tree's range lands at or under that full, and a full health
stays put -/
theorem heal_full_stays (full a : Nat) : heal full a full = full := by simp [heal]

end Health
