/-! the view fit (src/engine/Renderer.zig fit) over any screen extent: a whole pixel scale from
the height (160 to 180 rows); when that leaves under 320 columns the scale drops to width / 320
and the rows may grow to 240. Over every extent: the scale is at least 1, the view 320 to 420
wide and 160 to 240 high, inside the screen whenever the screen is 320 x 160 or more (no crop,
the bars are never negative), the width limited scale is the largest with 320 columns, and a
view taller than 180 comes only from a screen the height scale leaves under 320 columns.
Nat models zig's u32 (floor division); the bars are Int, `/ 2` floors like @divFloor. -/

namespace View

def baseW : Nat := 320
def baseH : Nat := 180
def maxW : Nat := 420
def maxH : Nat := 240
def minH : Nat := 160

def heightScale (h : Nat) : Nat :=
  if minH ≤ max h 1 / ((max h 1 + baseH - 1) / baseH) then (max h 1 + baseH - 1) / baseH
  else max (max h 1 / baseH) 1

abbrev narrow (w h : Nat) : Prop := w / heightScale h < baseW

def scale (w h : Nat) : Nat := if narrow w h then max (w / baseW) 1 else heightScale h

def rowsMax (w h : Nat) : Nat := if narrow w h then maxH else baseH

def viewW (w h : Nat) : Nat := min (max (w / scale w h) baseW) maxW

def viewH (w h : Nat) : Nat := min (max (max h 1 / scale w h) minH) (rowsMax w h)

def barX (w h : Nat) : Int := ((w : Int) - viewW w h * scale w h) / 2

def barY (w h : Nat) : Int := ((max h 1 : Int) - viewH w h * scale w h) / 2

theorem heightScale_pos (h : Nat) : 1 ≤ heightScale h := by
  unfold heightScale
  simp only [baseH, minH]
  by_cases hc : 160 ≤ max h 1 / ((max h 1 + 180 - 1) / 180) <;> simp only [hc] <;> simp <;> omega

theorem scale_pos (w h : Nat) : 1 ≤ scale w h := by
  have := heightScale_pos h
  by_cases hn : narrow w h <;> simp only [scale, hn] <;> simp <;> omega

theorem width_range (w h : Nat) : baseW ≤ viewW w h ∧ viewW w h ≤ maxW := by
  simp only [viewW, baseW, maxW]; omega

theorem rows_range (w h : Nat) : minH ≤ viewH w h ∧ viewH w h ≤ maxH := by
  by_cases hn : narrow w h <;> simp only [viewH, rowsMax, hn, minH, maxH, baseH] <;> simp <;>
    omega

theorem taller_only_narrow (w h : Nat) (ht : baseH < viewH w h) : narrow w h := by
  by_cases hn : narrow w h
  · exact hn
  · simp only [viewH, rowsMax, hn, baseH, minH] at ht; simp at ht; omega

/-- the height scale leaves at least 160 rows on a screen 160 or more high -/
theorem heightScale_rows (h : Nat) (hh : minH ≤ h) : minH ≤ h / heightScale h := by
  simp only [minH] at hh
  have hm : max h 1 = h := by omega
  unfold heightScale
  simp only [hm, baseH, minH]
  by_cases hc : 160 ≤ h / ((h + 180 - 1) / 180)
  · simp only [hc]; simp; exact hc
  · simp only [hc]; simp
    by_cases hs : h < 180
    · have : h / 180 = 0 := by omega
      rw [this]; simp; omega
    · have h1 : max (h / 180) 1 = h / 180 := by omega
      rw [h1, Nat.le_div_iff_mul_le (by omega)]
      have := Nat.div_mul_le_self h 180
      omega

theorem cols_fit (w h : Nat) (hw : baseW ≤ w) : baseW ≤ w / scale w h := by
  by_cases hn : narrow w h
  · simp only [scale, hn, baseW] at *
    simp
    have h1 : max (w / 320) 1 = w / 320 := by omega
    rw [h1, Nat.le_div_iff_mul_le (by omega)]
    have := Nat.div_mul_le_self w 320
    omega
  · simp only [scale, hn]; simp; simp only [narrow, baseW] at hn hw ⊢; omega

theorem rows_fit (w h : Nat) (hh : minH ≤ h) : minH ≤ h / scale w h := by
  have hrows := heightScale_rows h hh
  have hpos := heightScale_pos h
  by_cases hn : narrow w h
  · simp only [scale, hn]
    simp
    simp only [narrow, baseW] at hn
    have hlt : max (w / 320) 1 ≤ heightScale h := by
      have : w / 320 < heightScale h := by
        rw [Nat.div_lt_iff_lt_mul (by omega)]
        have := (Nat.div_lt_iff_lt_mul hpos).mp hn
        rw [Nat.mul_comm]; exact this
      omega
    exact Nat.le_trans hrows (Nat.div_le_div_left hlt (by omega))
  · simp only [scale, hn]; simp; exact hrows

/-- on a screen at least 320 x 160 the view fits whole: no crop, the bars not negative -/
theorem inside (w h : Nat) (hw : baseW ≤ w) (hh : minH ≤ h) :
    viewW w h * scale w h ≤ w ∧ viewH w h * scale w h ≤ h := by
  have hc := cols_fit w h hw
  have hr := rows_fit w h hh
  have hvw : viewW w h ≤ w / scale w h := by simp only [viewW, baseW, maxW] at *; omega
  have hvh : viewH w h ≤ h / scale w h := by
    have hm : max h 1 = h := by simp only [minH] at hh; omega
    have hrm : rowsMax w h ≤ maxH := by
      by_cases hn : narrow w h <;> simp only [rowsMax, hn] <;> simp [maxH, baseH]
    simp only [viewH, hm, minH, maxH] at *; omega
  constructor
  · exact Nat.le_trans (Nat.mul_le_mul_right _ hvw) (Nat.div_mul_le_self w _)
  · exact Nat.le_trans (Nat.mul_le_mul_right _ hvh) (Nat.div_mul_le_self h _)

theorem bars_nonneg (w h : Nat) (hw : baseW ≤ w) (hh : minH ≤ h) :
    0 ≤ barX w h ∧ 0 ≤ barY w h := by
  have ⟨hx, hy⟩ := inside w h hw hh
  have hx' : ((viewW w h * scale w h : Nat) : Int) ≤ w := by exact_mod_cast hx
  have hy' : ((viewH w h * scale w h : Nat) : Int) ≤ h := by exact_mod_cast hy
  simp only [minH] at hh
  have hmi : max (h : Int) 1 = h := by omega
  simp only [barX, barY, hmi]
  push_cast at *
  omega

/-- a narrow screen gets the largest scale that still shows 320 columns -/
theorem narrow_scale_largest (w h : Nat) (hn : narrow w h) (hw : baseW ≤ w) :
    w / (scale w h + 1) < baseW := by
  simp only [scale, hn, baseW] at *
  simp
  have h1 : max (w / 320) 1 = w / 320 := by omega
  rw [h1, Nat.div_lt_iff_lt_mul (by omega)]
  omega

end View
