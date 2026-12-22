/-
Proposition 3 of the synthetic paper in the illustrative example at
https://www.fashengxu.com/co-professor/

The paper was written for that page. A retailer pays `w` for each unit it orders, sells at `p`
and returns each unsold unit for the buyback price `b`.

  Assumption 1:  0 ≤ b ≤ w.
  Proposition 3: the retailer orders more as b rises.

It is read here as: at any two buyback prices that Assumption 1 allows, a best order exists,
and the higher price has the larger one.

What Lean found:

  * As printed, the proposition is false. At b = w no order is best (`as_printed_is_false`).
  * With b < w it holds (`proposition_3`).
  * The proof does not need 0 ≤ b: delete `h₀` and it still checks.

Checked with Lean 4.35.0 and Mathlib v4.35.0. In a Lean project with those versions, run

  lake env lean proposition-3.lean

To see Lean stop at the gap, change `b₂ < w` to `b₂ ≤ w` in `proposition_3` and run it again.
-/
import Mathlib

open MeasureTheory ProbabilityTheory Set

/-! ### The model -/

/-- Expected profit from an order of `q` units when demand `d` has distribution `F`:
`p` for each unit sold and `b` for each unit returned, less `w` for each unit ordered. -/
noncomputable def profit (F : Measure ℝ) (p w b q : ℝ) : ℝ :=
  ∫ d, (p * min q d + b * max (q - d) 0 - w * q) ∂F

/-- `q` is the retailer's best order: it earns more than every other order. -/
def BestOrder (F : Measure ℝ) (p w b q : ℝ) : Prop :=
  0 ≤ q ∧ ∀ x, 0 ≤ x → x ≠ q → profit F p w b x < profit F p w b q

/-- The demand model: demand is never negative, and its distribution function is continuous
and strictly increasing on `[0, ∞)`. -/
structure DemandModel (F : Measure ℝ) : Prop where
  prob : IsProbabilityMeasure F
  nonneg : ∀ᵐ d ∂F, 0 ≤ d
  continuous : Continuous (cdf F)
  increasing : StrictMonoOn (cdf F) (Ici 0)

variable {F : Measure ℝ} {p w b b₁ b₂ q x y : ℝ}

/-! ### What a larger order adds to profit -/

lemma integrable_profit (hF : DemandModel F) (hq : 0 ≤ q) :
    Integrable (fun d ↦ p * min q d + b * max (q - d) 0 - w * q) F := by
  have := hF.prob
  have h₁ : Integrable (fun d ↦ min q d) F :=
    .of_bound (by fun_prop) q <| hF.nonneg.mono fun d hd ↦ by
      rw [Real.norm_of_nonneg (le_min hq hd)]; exact min_le_left _ _
  have h₂ : Integrable (fun d ↦ max (q - d) 0) F :=
    .of_bound (by fun_prop) q <| hF.nonneg.mono fun d hd ↦ by
      rw [Real.norm_of_nonneg (le_max_right _ _)]; exact max_le (by linarith) hq
  exact ((h₁.const_mul p).add (h₂.const_mul b)).sub (integrable_const _)

/-- `m`, less `k` whenever demand is at most `q`, has expected value `m - k * cdf F q`. -/
lemma integral_event (hF : DemandModel F) (m k q : ℝ) :
    Integrable (fun d ↦ m - k * (Iic q).indicator 1 d) F ∧
      ∫ d, (m - k * (Iic q).indicator 1 d) ∂F = m - k * cdf F q := by
  have := hF.prob
  have hi : Integrable ((Iic q).indicator (1 : ℝ → ℝ)) F :=
    (integrable_const (1 : ℝ)).indicator measurableSet_Iic
  refine ⟨(integrable_const _).sub (hi.const_mul k), ?_⟩
  rw [integral_sub (integrable_const _) (hi.const_mul k), integral_const_mul,
    integral_indicator_one measurableSet_Iic, cdf_eq_real]
  simp

/-- Raising the order from `x` to `y` adds at most the marginal profit at `x`. -/
lemma gain_le (hF : DemandModel F) (hbp : b ≤ p) (hx : 0 ≤ x) (hxy : x ≤ y) :
    profit F p w b y - profit F p w b x ≤ (y - x) * ((p - w) - (p - b) * cdf F x) := by
  have hX := integrable_profit (p := p) (w := w) (b := b) hF hx
  have hY := integrable_profit (p := p) (w := w) (b := b) hF (hx.trans hxy)
  obtain ⟨hi, he⟩ := integral_event hF (p - w) (p - b) x
  rw [profit, profit, ← integral_sub hY hX, ← he, ← integral_const_mul]
  refine integral_mono (hY.sub hX) (hi.const_mul _) fun d ↦ ?_
  by_cases hd : d ≤ x
  · simp [indicator, hd, hd.trans hxy]; nlinarith
  · have hd' := (not_le.mp hd).le
    rcases le_total y d with hy | hy <;> simp [indicator, hd, hd', hy] <;> nlinarith

/-- Raising the order from `x` to `y` adds at least the marginal profit at `y`. -/
lemma le_gain (hF : DemandModel F) (hbp : b ≤ p) (hx : 0 ≤ x) (hxy : x ≤ y) :
    (y - x) * ((p - w) - (p - b) * cdf F y) ≤ profit F p w b y - profit F p w b x := by
  have hX := integrable_profit (p := p) (w := w) (b := b) hF hx
  have hY := integrable_profit (p := p) (w := w) (b := b) hF (hx.trans hxy)
  obtain ⟨hi, he⟩ := integral_event hF (p - w) (p - b) y
  rw [profit, profit, ← integral_sub hY hX, ← he, ← integral_const_mul]
  refine integral_mono (hi.const_mul _) (hY.sub hX) fun d ↦ ?_
  by_cases hd : d ≤ x
  · simp [indicator, hd, hd.trans hxy]; nlinarith
  · have hd' := (not_le.mp hd).le
    by_cases hy : d ≤ y
    · simp [indicator, hd', hy]; nlinarith
    · simp [indicator, hd', hy, (not_le.mp hy).le]; nlinarith

/-! ### When a best order exists -/

/-- Demand is never negative, so its distribution function starts at 0. -/
lemma cdf_zero (hF : DemandModel F) : cdf F 0 = 0 := by
  have := hF.prob
  have h : ∀ x < 0, cdf F x = 0 := fun x hx ↦ by
    rw [cdf_eq_real, measureReal_def, ENNReal.toReal_eq_zero_iff]
    exact .inl <| measure_mono_null (fun d hd ↦ not_le.mpr (lt_of_le_of_lt hd hx))
      (ae_iff.mp hF.nonneg)
  have h' : Filter.Tendsto (cdf F) (nhdsWithin 0 (Iio 0)) (nhds 0) :=
    tendsto_const_nhds.congr' <| eventually_mem_nhdsWithin.mono fun x hx ↦ (h x hx).symm
  exact tendsto_nhds_unique ((hF.continuous.tendsto 0).mono_left nhdsWithin_le_nhds) h'

/-- With `b < w < p` the retailer has a best order: where the distribution function equals
the critical ratio `(p - w) / (p - b)`. -/
lemma exists_best_order (hF : DemandModel F) (hwp : w < p) (hbw : b < w) :
    ∃ q, BestOrder F p w b q ∧ cdf F q = (p - w) / (p - b) := by
  have := hF.prob
  have hbp : 0 < p - b := by linarith
  have hr₀ : 0 < (p - w) / (p - b) := div_pos (by linarith) hbp
  have hr₁ : (p - w) / (p - b) < 1 := (div_lt_one hbp).mpr (by linarith)
  obtain ⟨M, hM⟩ := ((tendsto_cdf_atTop F).eventually (lt_mem_nhds hr₁)).exists_forall_of_atTop
  obtain ⟨q, ⟨hq, -⟩, hFq⟩ := intermediate_value_Icc (le_max_right M 0) hF.continuous.continuousOn
    ⟨(cdf_zero hF).trans_le hr₀.le, (hM _ (le_max_left M 0)).le⟩
  have hfoc : (p - w) - (p - b) * cdf F q = 0 := by rw [hFq]; field_simp; ring
  refine ⟨q, ⟨hq, fun x hx hne ↦ ?_⟩, hFq⟩
  rcases lt_or_gt_of_ne hne with h | h
  · -- A smaller order: go up to `q` through the midpoint `m`. Both steps gain.
    obtain ⟨m, hm⟩ : ∃ m, m = (x + q) / 2 := ⟨_, rfl⟩
    have hFm := hF.increasing (mem_Ici.mpr (by linarith : 0 ≤ m)) hq (by linarith)
    have h₁ := le_gain (w := w) hF (sub_pos.mp hbp).le hx (by linarith : x ≤ m)
    have h₂ := le_gain (w := w) hF (sub_pos.mp hbp).le (by linarith : 0 ≤ m) (by linarith : m ≤ q)
    rw [hfoc, mul_zero] at h₂
    have : 0 < (m - x) * ((p - w) - (p - b) * cdf F m) := mul_pos (by linarith) (by nlinarith)
    linarith
  · -- A larger order: go up from `q` through the midpoint `m`. Both steps lose.
    obtain ⟨m, hm⟩ : ∃ m, m = (q + x) / 2 := ⟨_, rfl⟩
    have hFm := hF.increasing hq (mem_Ici.mpr (by linarith : 0 ≤ m)) (by linarith)
    have h₁ := gain_le (w := w) hF (sub_pos.mp hbp).le hq (by linarith : q ≤ m)
    have h₂ := gain_le (w := w) hF (sub_pos.mp hbp).le (by linarith : 0 ≤ m) (by linarith : m ≤ x)
    rw [hfoc, mul_zero] at h₁
    have : (x - m) * ((p - w) - (p - b) * cdf F m) < 0 :=
      mul_neg_of_pos_of_neg (by linarith) (by nlinarith)
    linarith

/-! ### Proposition 3, with the missing condition -/

/-- The retailer orders more as `b` rises. -/
theorem proposition_3
    (hF : DemandModel F)       -- demand
    (hwp : w < p)              -- positive margin
    (h₀ : 0 ≤ b₁)              -- Assumption 1
    (h₁ : b₁ < b₂)             -- b rises
    (h₂ : b₂ < w) :            -- corrected
    ∃ q₁ q₂,                   -- two orders exist
      BestOrder F p w b₁ q₁ ∧  -- at b₁
      BestOrder F p w b₂ q₂ ∧  -- at b₂
      q₁ < q₂ := by            -- q₂ is larger
  obtain ⟨q₂, hq₂, hF₂⟩ := exists_best_order (b := b₂) hF hwp h₂
  obtain ⟨q₁, hq₁, hF₁⟩ := exists_best_order (b := b₁) hF hwp (by linarith)
  refine ⟨q₁, q₂, hq₁, hq₂, (hF.increasing.lt_iff_lt hq₁.1 hq₂.1).mp ?_⟩
  rw [hF₁, hF₂]
  exact div_lt_div_of_pos_left (by linarith) (by linarith) (by linarith)

/-! ### Proposition 3 as printed, and a counterexample -/

/-- The printed claim: Assumption 1 allows `b₂ = w`. -/
def AsPrinted : Prop :=
  ∀ (F : Measure ℝ) (p w b₁ b₂ : ℝ),
    DemandModel F → w < p → 0 ≤ b₁ → b₁ < b₂ → b₂ ≤ w →
      ∃ q₁ q₂, BestOrder F p w b₁ q₁ ∧ BestOrder F p w b₂ q₂ ∧ q₁ < q₂

/-- Exponential demand with mean 1 satisfies the demand model. -/
lemma demandModel_exponential : DemandModel (expMeasure 1) := by
  have hprob := isProbabilityMeasure_expMeasure one_pos
  have hpos : ∀ x, 0 ≤ x → cdf (expMeasure 1) x = 1 - Real.exp (-x) := fun x hx ↦ by
    simp [cdf_expMeasure_eq one_pos, hx]
  refine ⟨hprob, ?_, ?_, fun x hx y hy hxy ↦ ?_⟩
  · have h : expMeasure 1 (Iic 0) = 0 := by
      simpa [cdf_eq_real, measureReal_def, ENNReal.toReal_eq_zero_iff] using hpos 0 le_rfl
    exact ae_iff.mpr (measure_mono_null (fun d hd ↦ (not_le.mp hd).le) h)
  · rw [show (cdf (expMeasure 1) : ℝ → ℝ) = fun x ↦ if 0 ≤ x then 1 - Real.exp (-x) else 0 from
      funext fun x ↦ by simp [cdf_expMeasure_eq one_pos]]
    exact Continuous.if_le (by fun_prop) continuous_const continuous_const continuous_id
      fun x hx ↦ by simp [← hx]
  · rw [hpos x hx, hpos y hy]
    linarith [Real.exp_lt_exp.mpr (neg_lt_neg hxy)]

/-- At `p = 10` and `b = w = 6` an unsold unit costs nothing, so one more unit always pays. -/
lemma one_more_always_pays (hq : 0 ≤ q) :
    profit (expMeasure 1) 10 6 6 q < profit (expMeasure 1) 10 6 6 (q + 1) := by
  have h := le_gain (p := 10) (w := 6) (b := 6) demandModel_exponential (by norm_num) hq
    (by linarith : q ≤ q + 1)
  have hlt : cdf (expMeasure 1) (q + 1) < 1 := by
    have h₁ : 0 ≤ q + 1 := by linarith
    simp [cdf_expMeasure_eq one_pos, h₁, Real.exp_pos]
  nlinarith

/-- The printed claim is false: at `b₂ = w` no order is best. -/
theorem as_printed_is_false : ¬ AsPrinted := fun h ↦ by
  obtain ⟨-, q₂, -, ⟨hq, hbest⟩, -⟩ :=
    h (expMeasure 1) 10 6 0 6 demandModel_exponential (by norm_num) le_rfl (by norm_num) le_rfl
  exact (hbest (q₂ + 1) (by linarith) (by linarith)).not_gt (one_more_always_pays hq)

#print axioms proposition_3
#print axioms as_printed_is_false
