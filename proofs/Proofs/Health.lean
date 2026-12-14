import Proofs.Pieces

/-! the player's health in hp (src/game/player/health.zig, a heart 20): a hit takes away
saturating, a death is a hit that leaves nothing and the respawn refills to full, healing stops at
full. -/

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

/-- a hit on a living player leaves one or more hp, never above full: never at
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

/-- the stamina and mana bars' middle pieces: one per 10 points of the vessel, so one vessel
(10) adds one -/
def barMiddles (vessel : Nat) : Nat := vessel / 10

theorem bar_vessel_adds_one (m : Nat) : barMiddles (m + 10) = barMiddles m + 1 := by
  unfold barMiddles; omega

theorem bar_mono (m n : Nat) (h : m ≤ n) : barMiddles m ≤ barMiddles n := by
  unfold barMiddles; omega

theorem bar_start : barMiddles 25 = 2 := by decide

theorem bar_cap : barMiddles 145 = 14 := by decide

/-- a heal at any full of the skill tree's range lands at or under that full, and a full health
stays put -/
theorem heal_full_stays (full a : Nat) : heal full a full = full := by simp [heal]

/-! health follows the skill tree: the game's health and the skill tree's heart pieces (Game.hurt,
Game.add_heart_piece, Game.heal). `full` is the skill tree's max health, a parameter. -/

structure G where
  full : Nat
  health : Nat
  pieces : Nat
  deriving Repr

inductive Ev where
  | hurt (damage : Nat)
  | heal (amount : Nat)
  | piece

/-- a heart piece: the skill tree adds (Pieces.add, step 20, cap 160) and a risen max refills -/
def step (per cap : Nat) (g : G) : Ev → G
  | .hurt d => { g with health := after g.full g.health d }
  | .heal a => { g with health := heal g.health a g.full }
  | .piece =>
    let t := Pieces.add per 20 cap ⟨g.full, g.pieces⟩
    { full := t.value, pieces := t.pieces,
      health := if g.full < t.value then t.value else g.health }

def run (per cap : Nat) (g : G) : List Ev → G
  | [] => g
  | e :: es => run per cap (step per cap g e) es

/-- alive and within the max, with the skill tree's own invariant -/
def Inv (per cap : Nat) (g : G) : Prop :=
  0 < g.health ∧ g.health ≤ g.full ∧ g.full ≤ cap ∧ 0 < g.full ∧ g.pieces < per

theorem step_inv (per cap : Nat) (g : G) (e : Ev) (h : Inv per cap g) :
    Inv per cap (step per cap g e) := by
  obtain ⟨h1, h2, h3, h4, h5⟩ := h
  cases e with
  | hurt d =>
    simp only [step, Inv, after, hit]
    by_cases hd : g.health - d = 0 <;> simp [hd] <;> omega
  | heal a =>
    refine ⟨?_, ?_, h3, h4, h5⟩ <;> simp only [step, heal] <;> omega
  | piece =>
    simp only [step, Inv, Pieces.add]
    split
    · dsimp only; split <;> omega
    · simp only [Nat.min_def]; split <;> split <;> omega

/-- over every sequence of hits, heals and pieces: never dead at rest, never above the max,
and the max never above the cap -/
theorem run_inv (per cap : Nat) (es : List Ev) :
    ∀ g, Inv per cap g → Inv per cap (run per cap g es) := by
  induction es with
  | nil => intro g h; exact h
  | cons e es ih => intro g h; exact ih _ (step_inv per cap g e h)

/-- a max that rises refills health to it; one that stays (the cap) leaves health alone -/
theorem piece_refills (per cap : Nat) (g : G) (hlt : g.full < (step per cap g .piece).full) :
    (step per cap g .piece).health = (step per cap g .piece).full := by
  simp only [step] at *; simp [hlt]

theorem piece_full_never_lowers (per cap : Nat) (g : G) (h : g.full ≤ cap) :
    g.full ≤ (step per cap g .piece).full := by
  simp only [step, Pieces.add]; split <;> simp <;> omega

end Health
