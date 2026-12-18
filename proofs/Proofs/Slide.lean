/-! the stepped mover (src/engine/tile/grid.zig Grid.slide): a box walks px by px along a line
(engine/Bresenham.zig), an axis stopping at the first px whose leading edge enters a solid tile
of 16 px. Over every grid, box and walk: the leading edge test is exact (for a free box it says
solid exactly when the box one px on covers a solid tile), so a free box stays free on every px
of any walk: nothing tunnels at any speed. -/

namespace Slide

/-- solid tiles by tile x, tile y; px a lies in tile a / 16 (floored) -/
abbrev Solid := Int → Int → Bool

/-- the box from px a along, c across, n by m px, covers no solid tile (s read along, across) -/
def Free (s : Solid) (a c n m : Int) : Prop :=
  ∀ x y, a ≤ x → x < a + n → c ≤ y → y < c + m → s (x / 16) (y / 16) = false

/-- a solid tile at along t, across k .. k + count - 1 -/
def anySolid (s : Solid) (t k : Int) : Nat → Bool
  | 0 => false
  | count + 1 => s t k || anySolid s t (k + 1) count

/-- grid.zig enters_solid: the box (low a, across c, n by m) stepping d px along -/
def enters (s : Solid) (a c n m d : Int) : Bool :=
  if (if 0 < d then a + n - 1 else a) / 16 = ((if 0 < d then a + n - 1 else a) + d) / 16 then
    false
  else
    anySolid s (((if 0 < d then a + n - 1 else a) + d) / 16) (c / 16)
      ((c + m - 1) / 16 - c / 16 + 1).toNat

theorem anySolid_false (s : Solid) (t : Int) : ∀ (count : Nat) (k : Int),
    anySolid s t k count = false ↔ ∀ j, k ≤ j → j < k + count → s t j = false := by
  intro count
  induction count with
  | zero => intro k; simp [anySolid]; intro j h1 h2; omega
  | succ count ih =>
    intro k
    simp only [anySolid, Bool.or_eq_false_iff, ih]
    constructor
    · intro h j h1 h2
      by_cases hj : j = k
      · subst hj; exact h.1
      · exact h.2 j (by omega) (by omega)
    · intro h
      exact ⟨h k (by omega) (by omega), fun j h1 h2 => h j (by omega) (by omega)⟩

/-- a free box one px on is free exactly when its new leading column is -/
theorem free_step (s : Solid) (a c n m d : Int) (hn : 1 ≤ n) (hd : d = 1 ∨ d = -1)
    (free : Free s a c n m) :
    Free s (a + d) c n m ↔
      ∀ y, c ≤ y → y < c + m → s (((if 0 < d then a + n - 1 else a) + d) / 16) (y / 16) = false := by
  constructor
  · intro after y h1 h2
    rcases hd with hd | hd <;> subst hd <;> simp <;>
      exact after _ y (by omega) (by omega) h1 h2
  · intro edge x y h1 h2 h3 h4
    by_cases old : a ≤ x ∧ x < a + n
    · exact free x y old.1 old.2 h3 h4
    · have hx : x = (if 0 < d then a + n - 1 else a) + d := by
        rcases hd with hd | hd <;> subst hd <;> simp <;> omega
      rw [hx]; exact edge y h3 h4

/-- the leading edge test is exact: for a free box it says clear exactly when the box one px on
is free (grid.zig tests only the entered tiles) -/
theorem enters_exact (s : Solid) (a c n m d : Int) (hn : 1 ≤ n) (hm : 1 ≤ m)
    (hd : d = 1 ∨ d = -1) (free : Free s a c n m) :
    enters s a c n m d = false ↔ Free s (a + d) c n m := by
  rw [free_step s a c n m d hn hd free]
  generalize he : (if 0 < d then a + n - 1 else a) = e
  have he_in : a ≤ e ∧ e < a + n := by
    rcases hd with hd | hd <;> subst hd <;> simp at he <;> omega
  unfold enters
  rw [he]
  by_cases same : e / 16 = (e + d) / 16
  · simp only [same, ite_true]
    constructor
    · intro _ y h1 h2; rw [← same]; exact free e y he_in.1 he_in.2 h1 h2
    · intro _; trivial
  · simp only [same, ite_false]
    rw [anySolid_false]
    have span : c / 16 ≤ (c + m - 1) / 16 := by omega
    have count : (((c + m - 1) / 16 - c / 16 + 1).toNat : Int) = (c + m - 1) / 16 - c / 16 + 1 :=
      Int.toNat_of_nonneg (by omega)
    constructor
    · intro tiles y h1 h2
      exact tiles (y / 16) (by omega) (by omega)
    · intro column j h1 h2
      by_cases low : 16 * j ≤ c
      · have := column c (by omega) (by omega)
        have hj : c / 16 = j := by omega
        rw [hj] at this; exact this
      · have := column (16 * j) (by omega) (by omega)
        have hj : 16 * j / 16 = j := by omega
        rw [hj] at this; exact this

/-- the grid read along y: along and across swapped -/
def swap (s : Solid) : Solid := fun a c => s c a

theorem free_swap (s : Solid) (x y w h : Int) : Free s x y w h ↔ Free (swap s) y x h w := by
  constructor
  · intro f a c h1 h2 h3 h4; exact f c a h3 h4 h1 h2
  · intro f a c h1 h2 h3 h4; exact f c a h3 h4 h1 h2

/-- a walk's state: the box's low px corner (the position's px plus the box offsets) and the
axes a wall stopped -/
structure State where
  x : Int
  y : Int
  stopX : Bool
  stopY : Bool

def stepX (s : Solid) (w h : Int) (st : State) (dx : Int) : State :=
  if dx = 0 ∨ st.stopX = true then st
  else if enters s st.x st.y w h dx then { st with stopX := true }
  else { st with x := st.x + dx }

def stepY (s : Solid) (w h : Int) (st : State) (dy : Int) : State :=
  if dy = 0 ∨ st.stopY = true then st
  else if enters (swap s) st.y st.x h w dy then { st with stopY := true }
  else { st with y := st.y + dy }

/-- the walk over a line's px steps, x before y in each (grid.zig slide) -/
def walk (s : Solid) (w h : Int) : State → List (Int × Int) → State
  | st, [] => st
  | st, (dx, dy) :: rest => walk s w h (stepY s w h (stepX s w h st dx) dy) rest

def Unit (d : Int) : Prop := d = -1 ∨ d = 0 ∨ d = 1

theorem stepX_free (s : Solid) (w h : Int) (hw : 1 ≤ w) (hh : 1 ≤ h) (st : State) (dx : Int)
    (hd : Unit dx) (free : Free s st.x st.y w h) :
    Free s (stepX s w h st dx).x (stepX s w h st dx).y w h := by
  unfold stepX
  by_cases skip : dx = 0 ∨ st.stopX = true
  · simp only [skip, ite_true]; exact free
  · simp only [skip, ite_false]
    have hd' : dx = 1 ∨ dx = -1 := by unfold Unit at hd; omega
    cases hit : enters s st.x st.y w h dx
    · simp only [Bool.false_eq_true, ite_false]
      exact (enters_exact s st.x st.y w h dx hw hh hd' free).mp hit
    · simp only [ite_true]; exact free

theorem stepY_free (s : Solid) (w h : Int) (hw : 1 ≤ w) (hh : 1 ≤ h) (st : State) (dy : Int)
    (hd : Unit dy) (free : Free s st.x st.y w h) :
    Free s (stepY s w h st dy).x (stepY s w h st dy).y w h := by
  unfold stepY
  by_cases skip : dy = 0 ∨ st.stopY = true
  · simp only [skip, ite_true]; exact free
  · simp only [skip, ite_false]
    have hd' : dy = 1 ∨ dy = -1 := by unfold Unit at hd; omega
    rw [free_swap] at free
    cases hit : enters (swap s) st.y st.x h w dy
    · simp only [Bool.false_eq_true, ite_false]
      rw [free_swap]
      exact (enters_exact (swap s) st.y st.x h w dy hh hw hd' free).mp hit
    · simp only [ite_true]; rw [free_swap]; exact free

/-- nothing tunnels: a free box stays free over any walk of unit px steps -/
theorem walk_free (s : Solid) (w h : Int) (hw : 1 ≤ w) (hh : 1 ≤ h) :
    ∀ (steps : List (Int × Int)) (st : State), (∀ p ∈ steps, Unit p.1 ∧ Unit p.2) →
      Free s st.x st.y w h → Free s (walk s w h st steps).x (walk s w h st steps).y w h := by
  intro steps
  induction steps with
  | nil => intro st _ free; exact free
  | cons p rest ih =>
    intro st units free
    obtain ⟨dx, dy⟩ := p
    have hp := units (dx, dy) (List.mem_cons_self ..)
    simp only [walk]
    apply ih _ (fun q hq => units q (List.mem_cons_of_mem _ hq))
    exact stepY_free s w h hw hh _ dy hp.2 (stepX_free s w h hw hh st dx hp.1 free)

/-- engine/Bresenham.zig: the steps between a line's px, one px an axis -/
def lineSteps : Nat → Int → Int → Int → Int → Int → Int → Int → Int → Int → List (Int × Int)
  | 0, _, _, _, _, _, _, _, _, _ => []
  | fuel + 1, px, py, tx, ty, dx, dy, sx, sy, err =>
    if px = tx ∧ py = ty then []
    else
      let mx := if 2 * err ≥ dy then sx else 0
      let err1 := if 2 * err ≥ dy then err + dy else err
      let my := if 2 * err ≤ dx then sy else 0
      let err2 := if 2 * err ≤ dx then err1 + dx else err1
      (mx, my) :: lineSteps fuel (px + mx) (py + my) tx ty dx dy sx sy err2

def line (fx fy tx ty : Int) : List (Int × Int) :=
  let dx : Int := (tx - fx).natAbs
  let dy : Int := -((ty - fy).natAbs : Int)
  lineSteps ((tx - fx).natAbs + (ty - fy).natAbs + 1) fx fy tx ty dx dy
    (if fx < tx then 1 else -1) (if fy < ty then 1 else -1) (dx + dy)

theorem lineSteps_units (tx ty dx dy sx sy : Int) (hx : sx = 1 ∨ sx = -1)
    (hy : sy = 1 ∨ sy = -1) : ∀ (fuel : Nat) (px py err : Int),
      ∀ p ∈ lineSteps fuel px py tx ty dx dy sx sy err, Unit p.1 ∧ Unit p.2 := by
  intro fuel
  induction fuel with
  | zero => intro px py err p hp; simp [lineSteps] at hp
  | succ fuel ih =>
    intro px py err p hp
    simp only [lineSteps] at hp
    split at hp
    · simp at hp
    · rcases List.mem_cons.mp hp with h | h
      · subst h; constructor <;> (unfold Unit; split <;> omega)
      · exact ih _ _ _ p h

/-- grid.zig slide: the position and step in subpixels (256 a px), the box's px offsets and
size; the end in subpixels, snug against a wall on a stopped axis, and the stopped axes -/
def slide (s : Solid) (px py sx sy ox oy w h : Int) : Int × Int × Bool × Bool :=
  let tx := px + sx
  let ty := py + sy
  let st := walk s w h ⟨px / 256 + ox, py / 256 + oy, false, false⟩
    (line (px / 256) (py / 256) (tx / 256) (ty / 256))
  let ex := if st.stopX then (st.x - ox) * 256 + (if 0 < sx then 255 else 0) else tx
  let ey := if st.stopY then (st.y - oy) * 256 + (if 0 < sy then 255 else 0) else ty
  (ex, ey, st.stopX, st.stopY)

/-- a slide started free ends free, at any speed: every px of its line is a unit step -/
theorem slide_free (s : Solid) (px py sx sy ox oy w h : Int) (hw : 1 ≤ w) (hh : 1 ≤ h)
    (free : Free s (px / 256 + ox) (py / 256 + oy) w h) :
    let st := walk s w h ⟨px / 256 + ox, py / 256 + oy, false, false⟩
      (line (px / 256) (py / 256) ((px + sx) / 256) ((py + sy) / 256))
    Free s st.x st.y w h := by
  intro st
  apply walk_free s w h hw hh
  · unfold line
    apply lineSteps_units
    · split <;> simp
    · split <;> simp
  · exact free

end Slide
