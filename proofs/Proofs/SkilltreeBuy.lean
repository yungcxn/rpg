/-! skilltree.buy over any node table that passes the comptime checks of skilltree/node.zig
(parents and alts before their children, an alt only with a parent, a weapon's body before it, no
free node). Nodes are indices into the table; test/vector.zig replays the real table against the
zig Skilltree. -/

set_option linter.unusedSimpArgs false

namespace SkilltreeBuy

structure Entry where
  parent : Option Nat
  alt : Option Nat
  /-- the node that brings the body the level this one gives a weapon -/
  body : Option Nat
  cost : Nat
  deriving Repr

abbrev Table := List Entry

/-- the comptime checks: links and bodies point backwards, an alt needs a parent, no node is free -/
def WF (t : Table) : Prop :=
  ∀ i (e : Entry), t[i]? = some e →
    (∀ p, e.parent = some p → p < i) ∧
    (∀ a, e.alt = some a → a < i ∧ e.parent ≠ none) ∧ 0 < e.cost ∧ (∀ b, e.body = some b → b < i)

structure State where
  owned : List Nat
  enhancers : Nat
  deriving Repr

inductive Buy where
  | bought | owned | locked | smallBody | tooDear
  deriving DecidableEq, Repr

def reaches (owned : List Nat) (e : Entry) : Bool :=
  match e.parent with
  | none => true
  | some p => owned.contains p || (match e.alt with | some a => owned.contains a | none => false)

def carried (owned : List Nat) (e : Entry) : Bool :=
  match e.body with
  | none => true
  | some b => owned.contains b

def canBuy (t : Table) (s : State) (n : Nat) : Buy :=
  match t[n]? with
  | none => .locked
  | some e =>
    if s.owned.contains n then .owned
    else if !reaches s.owned e then .locked
    else if !carried s.owned e then .smallBody
    else if s.enhancers < e.cost then .tooDear
    else .bought

def buy (t : Table) (s : State) (n : Nat) : State × Buy :=
  match t[n]? with
  | none => (s, .locked)
  | some e =>
    if canBuy t s n = .bought then
      ({ owned := s.owned ++ [n], enhancers := s.enhancers - e.cost }, .bought)
    else (s, canBuy t s n)

def run (t : Table) (s : State) : List Nat → State
  | [] => s
  | n :: ns => run t (buy t s n).1 ns

def costOf (t : Table) (i : Nat) : Nat := (t[i]?.map (·.cost)).getD 0

/-- a node is grounded when a chain of parents (or alts) ends at a root -/
inductive Grounded (t : Table) : Nat → Prop
  | root {i e} : t[i]? = some e → e.parent = none → Grounded t i
  | par {i e p} : t[i]? = some e → e.parent = some p → Grounded t p → Grounded t i
  | alt {i e a} : t[i]? = some e → e.alt = some a → Grounded t a → Grounded t i

def Inv (t : Table) (e0 : Nat) (s : State) : Prop :=
  s.owned.Nodup ∧
  (∀ i ∈ s.owned, Grounded t i ∧
    ∃ e, t[i]? = some e ∧ reaches s.owned e = true ∧ carried s.owned e = true) ∧
  s.enhancers + (s.owned.map (costOf t)).sum = e0

theorem reaches_mono (o : List Nat) (n : Nat) (e : Entry) (h : reaches o e = true) :
    reaches (o ++ [n]) e = true := by
  unfold reaches at *
  cases hp : e.parent with
  | none => rfl
  | some p =>
    rw [hp] at h
    cases ha : e.alt with
    | none => simp_all [List.contains_iff_mem]
    | some a => simp_all [List.contains_iff_mem]; grind

theorem carried_mono (o : List Nat) (n : Nat) (e : Entry) (h : carried o e = true) :
    carried (o ++ [n]) e = true := by
  unfold carried at *
  cases hb : e.body <;> simp_all [List.contains_iff_mem]

theorem init_inv (t : Table) (e0 : Nat) : Inv t e0 ⟨[], e0⟩ := by
  simp [Inv]

/-- a node reaches by a parent or alt that is owned and grounded -/
theorem reaches_grounded (t : Table) (o : List Nat) (n : Nat) (e : Entry)
    (hn : t[n]? = some e) (hg : ∀ i ∈ o, Grounded t i) (h : reaches o e = true) :
    Grounded t n := by
  unfold reaches at h
  split at h
  · rename_i hp; exact .root hn hp
  · rename_i p hp
    split at h
    · rename_i a ha
      simp [List.contains_iff_mem] at h
      rcases h with h | h
      · exact .par hn hp (hg p h)
      · exact .alt hn ha (hg a h)
    · simp [List.contains_iff_mem] at h
      exact .par hn hp (hg p h)
    
theorem canBuy_bought (t : Table) (s : State) (n : Nat) (e : Entry) (hn : t[n]? = some e) :
    canBuy t s n = .bought ↔
      (n ∉ s.owned ∧ reaches s.owned e = true ∧ carried s.owned e = true ∧
        e.cost ≤ s.enhancers) := by
  simp only [canBuy, hn]
  by_cases h1 : s.owned.contains n = true
  · have : n ∈ s.owned := by simpa [List.contains_iff_mem] using h1
    simp [h1, this]
  · have h1' : n ∉ s.owned := by simpa [List.contains_iff_mem] using h1
    by_cases h2 : reaches s.owned e = true
    · by_cases hc : carried s.owned e = true
      · by_cases h3 : s.enhancers < e.cost
        · simp [h1, h1', h2, hc, h3]
        · simp [h1, h1', h2, hc, h3]; omega
      · simp [h1, h1', h2, hc]
    · simp [h1, h1', h2]

theorem buy_inv (t : Table) (e0 : Nat) (s : State) (n : Nat) (h : Inv t e0 s) :
    Inv t e0 (buy t s n).1 := by
  obtain ⟨hnd, hown, hsum⟩ := h
  unfold buy
  split
  · exact ⟨hnd, hown, hsum⟩
  · rename_i e hn
    split
    · rename_i hb
      obtain ⟨hnot, hreach, hbody, hle⟩ := (canBuy_bought t s n e hn).1 hb
      refine ⟨?_, ?_, ?_⟩
      · simp [List.nodup_append, hnd]
        intro a ha h
        exact hnot (h ▸ ha)
      · intro i hi
        have hgr : ∀ j ∈ s.owned, Grounded t j := fun j hj => (hown j hj).1
        simp only [List.mem_append, List.mem_singleton] at hi
        rcases hi with hi | rfl
        · obtain ⟨hg, e', he', hr', hb'⟩ := hown i hi
          exact ⟨hg, e', he', reaches_mono _ _ _ hr', carried_mono _ _ _ hb'⟩
        · exact ⟨reaches_grounded t _ _ e hn hgr hreach, e, hn, reaches_mono _ _ _ hreach,
            carried_mono _ _ _ hbody⟩
      · simp [costOf, hn] at *
        omega
    · exact ⟨hnd, hown, hsum⟩

theorem run_inv (t : Table) (e0 : Nat) (ns : List Nat) (s : State) (h : Inv t e0 s) :
    Inv t e0 (run t s ns) := by
  induction ns generalizing s with
  | nil => exact h
  | cons n ns ih => exact ih _ (buy_inv t e0 s n h)

/-- every buy sequence from the start: an owned node is grounded and reaches its parent or
alt, no node twice, and the enhancers plus the costs of the owned nodes stay what they were -/
theorem every_sequence (t : Table) (e0 : Nat) (ns : List Nat) :
    Inv t e0 (run t ⟨[], e0⟩ ns) := run_inv t e0 ns _ (init_inv t e0)

/-- the level rule: whatever is bought in whatever order, an owned weapon level has its body's -/
theorem no_weapon_above_its_body (t : Table) (e0 : Nat) (ns : List Nat) (i b : Nat) (e : Entry)
    (hi : i ∈ (run t ⟨[], e0⟩ ns).owned) (hn : t[i]? = some e) (hb : e.body = some b) :
    b ∈ (run t ⟨[], e0⟩ ns).owned := by
  obtain ⟨_, e', he', _, hc⟩ := (every_sequence t e0 ns).2.1 i hi
  have : e' = e := by simpa [hn] using he'.symm
  subst this
  simpa [carried, hb, List.contains_iff_mem] using hc

theorem enhancers_never_grow (t : Table) (s : State) (n : Nat) :
    (buy t s n).1.enhancers ≤ s.enhancers := by
  unfold buy; split
  · simp
  · split <;> simp_all <;> omega

/-- a refused buy changes nothing -/
theorem refused_changes_nothing (t : Table) (s : State) (n : Nat) (h : (buy t s n).2 ≠ .bought) :
    (buy t s n).1 = s := by
  unfold buy at *; split at *
  · rfl
  · split at * <;> simp_all

/-- a bought node costs exactly its cost and is owned after -/
theorem bought_effect (t : Table) (s : State) (n : Nat) (e : Entry) (hn : t[n]? = some e)
    (h : (buy t s n).2 = .bought) :
    (buy t s n).1.enhancers = s.enhancers - e.cost ∧ e.cost ≤ s.enhancers ∧
    (buy t s n).1.owned = s.owned ++ [n] := by
  have key : canBuy t s n = .bought := by
    unfold buy at h; simp only [hn] at h; split at h
    · assumption
    · rename_i hne; simp [hne] at h
  have ⟨_, _, _, hle⟩ := (canBuy_bought t s n e hn).1 key
  unfold buy; simp only [hn, key]; simp
  exact hle

/-- the result code says what the state was -/
theorem code_spec (t : Table) (s : State) (n : Nat) (e : Entry) (hn : t[n]? = some e) :
    ((buy t s n).2 = .owned ↔ n ∈ s.owned) ∧
    ((buy t s n).2 = .locked ↔ n ∉ s.owned ∧ reaches s.owned e = false) ∧
    ((buy t s n).2 = .smallBody ↔
      n ∉ s.owned ∧ reaches s.owned e = true ∧ carried s.owned e = false) ∧
    ((buy t s n).2 = .tooDear ↔ n ∉ s.owned ∧ reaches s.owned e = true ∧
      carried s.owned e = true ∧ s.enhancers < e.cost) ∧
    ((buy t s n).2 = .bought ↔ n ∉ s.owned ∧ reaches s.owned e = true ∧
      carried s.owned e = true ∧ e.cost ≤ s.enhancers) := by
  unfold buy canBuy
  simp only [hn]
  by_cases h1 : s.owned.contains n = true
  · have : n ∈ s.owned := by simpa [List.contains_iff_mem] using h1
    simp [h1, this]
  · have h1' : n ∉ s.owned := by simpa [List.contains_iff_mem] using h1
    by_cases h2 : reaches s.owned e = true
    · by_cases hc : carried s.owned e = true
      · by_cases h3 : s.enhancers < e.cost
        · simp [h1, h1', h2, hc, h3]
        · simp [h1, h1', h2, hc, h3]; omega
      · have hc' : carried s.owned e = false := by simpa using hc
        simp [h1, h1', h2, hc, hc']
    · have h2' : reaches s.owned e = false := by simpa using h2
      simp [h1, h1', h2, h2']

theorem run_append (t : Table) (s : State) (xs ys : List Nat) :
    run t s (xs ++ ys) = run t (run t s xs) ys := by
  induction xs generalizing s with
  | nil => rfl
  | cons x xs ih => exact ih _

def prefixCost (t : Table) (k : Nat) : Nat := ((List.range k).map (costOf t)).sum

theorem prefixCost_succ (t : Table) (k : Nat) :
    prefixCost t (k + 1) = prefixCost t k + costOf t k := by
  simp [prefixCost, List.range_succ]

theorem prefixCost_mono (t : Table) (k m : Nat) (h : k ≤ m) : prefixCost t k ≤ prefixCost t m := by
  induction m with
  | zero => have : k = 0 := by omega
            subst this; exact Nat.le_refl _
  | succ m ih =>
    by_cases hk : k = m + 1
    · subst hk; exact Nat.le_refl _
    · have := ih (by omega); rw [prefixCost_succ]; omega

theorem buy_next (t : Table) (hwf : WF t) (e0 k : Nat) (hk : k < t.length)
    (hE : prefixCost t (k + 1) ≤ e0) :
    buy t ⟨List.range k, e0 - prefixCost t k⟩ k =
      (⟨List.range k ++ [k], e0 - prefixCost t (k + 1)⟩, .bought) := by
  obtain ⟨e, hn⟩ : ∃ e, t[k]? = some e := ⟨t[k], by simp [hk]⟩
  have hc : costOf t k = e.cost := by simp [costOf, hn]
  have hs := prefixCost_succ t k
  have hcost := (hwf k e hn).2.2.1
  have hreach : reaches (List.range k) e = true := by
    unfold reaches
    cases hp : e.parent with
    | none => rfl
    | some p =>
      have := (hwf k e hn).1 p hp
      simp [List.contains_iff_mem, this]
  have hcar : carried (List.range k) e = true := by
    unfold carried
    cases hb : e.body with
    | none => rfl
    | some b =>
      have := (hwf k e hn).2.2.2 b hb
      simp [List.contains_iff_mem, this]
  have hb : canBuy t ⟨List.range k, e0 - prefixCost t k⟩ k = .bought :=
    (canBuy_bought t _ k e hn).2 ⟨by simp, hreach, hcar, by simp only []; omega⟩
  unfold buy
  simp only [hn, hb, ite_true]
  simp only [State.mk.injEq, Prod.mk.injEq, and_true]
  refine ⟨trivial, ?_⟩
  omega

/-- with enough enhancers, buying the nodes in table order buys every one of them -/
theorem whole_skilltree (t : Table) (hwf : WF t) (e0 : Nat) (hE : prefixCost t t.length ≤ e0) :
    run t ⟨[], e0⟩ (List.range t.length) =
      ⟨List.range t.length, e0 - prefixCost t t.length⟩ := by
  suffices ∀ k, k ≤ t.length → run t ⟨[], e0⟩ (List.range k) =
      ⟨List.range k, e0 - prefixCost t k⟩ from this _ (Nat.le_refl _)
  intro k
  induction k with
  | zero => intro _; simp [run, prefixCost]
  | succ k ih =>
    intro hk
    have h1 := ih (by omega)
    have h2 := prefixCost_mono t (k + 1) t.length hk
    rw [List.range_succ, run_append, h1]
    simp only [run]
    rw [buy_next t hwf e0 k (by omega) (by omega)]

end SkilltreeBuy
