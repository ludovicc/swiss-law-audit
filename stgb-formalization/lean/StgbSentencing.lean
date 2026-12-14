/-
  StgbSentencing.lean
  Executable Lean 4 formalization and boundary/cliff verification of Swiss
  Criminal Code offence classification, concurrence (Asperationsprinzip),
  and statutes of limitations (Schweizerisches Strafgesetzbuch, StGB, SR 311.0,
  Art. 10, 34, 40, 49, 97, 99, 101, 103, 106, 109 — active 2026-11-01 consolidation).

  Durations of imprisonment are modeled in exact integer days (1 year = 365 days;
  3 years = 1095 days; 5 years = 1825 days; 10 years = 3650 days; 20 years = 7300 days).
-/

namespace SwissStgb2026

-- =========================================================================
-- 1. Statutory Constants (2026-11-01 Active Consolidation, SR 311.0)
-- =========================================================================

def daysPerYear       : Nat := 365
def oneYearDays       : Nat := 365
def threeYearsDays    : Nat := 1095   -- Art. 10 Abs. 2 / Art. 97 Abs. 1 lit. b–c
def fiveYearsDays     : Nat := 1825   -- Art. 99 Abs. 1 lit. c–d
def tenYearsDays      : Nat := 3650   -- Art. 99 Abs. 1 lit. b–c
def maxPrisonDays     : Nat := 7300   -- Art. 40 Abs. 2: 20 years fixed-term cap
def minPrisonDays     : Nat := 3      -- Art. 40 Abs. 1: 3 days minimum
def minFineUnits      : Nat := 3      -- Art. 34 Abs. 1: 3 Tagessätze minimum
def maxFineUnits      : Nat := 180    -- Art. 34 Abs. 1: 180 Tagessätze maximum
def maxContraventionChf : Nat := 10000 -- Art. 106 Abs. 1: CHF 10,000 default Busse cap

-- =========================================================================
-- 2. Penalty & Offence Classification Model (Art. 10, 103 StGB)
-- =========================================================================

/-- Maximum threatened penalty (or pronounced sentence) tier. -/
inductive Penalty where
  | fine         : Penalty               -- Busse (Art. 103 / 106)
  | monetary     : Nat -> Penalty        -- Geldstrafe in Tagessätzen (Art. 34: 3..180)
  | prison       : Nat -> Penalty        -- Fixed-term Freiheitsstrafe in days (Art. 40)
  | life         : Penalty               -- Lebenslängliche Freiheitsstrafe (Art. 40 Abs. 2)
  deriving DecidableEq, Repr

/-- Tripartite Swiss offence classification (Art. 10 & Art. 103 StGB). -/
inductive OffenceClass where
  | uebertretung : OffenceClass  -- Contravention (Busse only, Art. 103)
  | vergehen     : OffenceClass  -- Misdemeanour (Geldstrafe or prison <= 3 yrs, Art. 10 Abs. 3)
  | verbrechen   : OffenceClass  -- Felony (prison > 3 yrs or life, Art. 10 Abs. 2)
  deriving DecidableEq, Repr

/-- Exact statutory classification from maximum threatened penalty (Art. 10, 103 StGB). -/
def classifyOffence : Penalty -> OffenceClass
  | .fine       => .uebertretung
  | .monetary _ => .vergehen
  | .prison d   => if d > threeYearsDays then .verbrechen else .vergehen
  | .life       => .verbrechen

/-- Total severity rank of a penalty (used to verify monotonicity of limitation periods). -/
def severityRank : Penalty -> Nat
  | .fine       => 0
  | .monetary u => 1 + u
  | .prison d   => 1000 + d
  | .life       => 100000

-- =========================================================================
-- 3. Statutes of Limitations (Art. 97, 99, 101, 109 StGB)
-- =========================================================================

/-- Prosecution limitation period in years (Verfolgungsverjährung, Art. 97 Abs. 1 & Art. 109 StGB).
    Returns `none` for imprescriptible crimes under Art. 101 StGB. -/
def prosecutionLimitationYears (p : Penalty) (imprescriptible : Bool := false) : Option Nat :=
  if imprescriptible then none
  else
    match p with
    | .life       => some 30  -- Art. 97 Abs. 1 lit. a
    | .prison d   =>
      if d > threeYearsDays then some 15       -- Art. 97 Abs. 1 lit. b (> 3 years)
      else if d == threeYearsDays then some 10 -- Art. 97 Abs. 1 lit. c (= 3 years)
      else some 7                              -- Art. 97 Abs. 1 lit. d (other penalty)
    | .monetary _ => some 7                    -- Art. 97 Abs. 1 lit. d (other penalty)
    | .fine       => some 3                    -- Art. 109 (Übertretung)

/-- Execution limitation period in years (Vollstreckungsverjährung, Art. 99 Abs. 1 & Art. 109 StGB). -/
def executionLimitationYears : Penalty -> Nat
  | .life       => 30  -- Art. 99 Abs. 1 lit. a
  | .prison d   =>
    if d >= tenYearsDays then 25       -- Art. 99 Abs. 1 lit. b (>= 10 years)
    else if d >= fiveYearsDays then 20 -- Art. 99 Abs. 1 lit. c (>= 5 and < 10 years)
    else if d > oneYearDays then 15    -- Art. 99 Abs. 1 lit. d (> 1 and < 5 years)
    else 5                             -- Art. 99 Abs. 1 lit. e (<= 1 year: "andere Strafe")
  | .monetary _ => 5                   -- Art. 99 Abs. 1 lit. e ("andere Strafe")
  | .fine       => 3                   -- Art. 109 (Übertretung)

-- =========================================================================
-- 4. Concurrence / Asperationsprinzip (Art. 49 Abs. 1 StGB)
-- =========================================================================

/-- Art. 49 Abs. 1 StGB: Combined maximum for multiple fixed-term prison offences
    is at most 1.5x the heaviest offence's max, capped at the statutory genre max (20 yrs). -/
def asperationPrisonMax (heaviestMaxDays : Nat) : Nat :=
  min (heaviestMaxDays + heaviestMaxDays / 2) maxPrisonDays

/-- Art. 49 Abs. 1 StGB: Combined maximum for multiple monetary-penalty offences
    is at most 1.5x the heaviest offence's max, capped at 180 Tagessätze (Art. 34 Abs. 1). -/
def asperationMonetaryMax (heaviestMaxUnits : Nat) : Nat :=
  min (heaviestMaxUnits + heaviestMaxUnits / 2) maxFineUnits

-- =========================================================================
-- 5. Formal Verification Theorems (Zero sorry, Pure Lean 4 Kernel)
-- =========================================================================

/-- Theorem 1 (Clean Tripartite Partition, Art. 10 & Art. 103 StGB):
    Every fixed-term prison threshold cleanly separates Vergehen (<= 3 yrs)
    from Verbrechen (> 3 yrs), with no overlap and no gap. -/
theorem felony_boundary_exact (d : Nat) :
    classifyOffence (.prison d) = .verbrechen ↔ d > threeYearsDays := by
  simp [classifyOffence]

/-- Theorem 2 (Exact 3-Year Double Cliff in Prosecution Limitation, Art. 97 Abs. 1):
    Around the 3-year statutory ceiling (1,095 days), a 1-day change produces
    two sharp discontinuities:
    - 3 years - 1 day (1,094 days) -> 7 years (lit. d, Vergehen)
    - exactly 3 years (1,095 days) -> 10 years (lit. c, Vergehen)  [+3 years]
    - 3 years + 1 day (1,096 days) -> 15 years (lit. b, Verbrechen) [+5 years] -/
theorem prosecution_three_year_double_cliff :
    prosecutionLimitationYears (.prison 1094) = some 7 ∧
    prosecutionLimitationYears (.prison 1095) = some 10 ∧
    prosecutionLimitationYears (.prison 1096) = some 15 ∧
    classifyOffence (.prison 1095) = .vergehen ∧
    classifyOffence (.prison 1096) = .verbrechen := by
  decide

/-- Theorem 3 (Exact 1-Year Execution Limitation Cliff, Art. 99 Abs. 1 lit. d–e):
    A single extra day of pronounced imprisonment above 1 year (365 -> 366 days)
    TRIPLES the execution limitation period from 5 years to 15 years (+10 years). -/
theorem execution_one_year_cliff_triples :
    executionLimitationYears (.prison 365) = 5 ∧
    executionLimitationYears (.prison 366) = 15 := by
  decide

/-- Theorem 4 (Monotonicity of Fixed-Term Prosecution Limitation, Art. 97 Abs. 1):
    A higher statutory maximum prison term never produces a shorter prosecution
    limitation period. -/
theorem prosecution_prison_monotone (a b : Nat) (h : a ≤ b) :
    match prosecutionLimitationYears (.prison a), prosecutionLimitationYears (.prison b) with
    | some la, some lb => la ≤ lb
    | _, _ => True := by
  simp only [prosecutionLimitationYears, threeYearsDays]
  by_cases ha1 : a > 1095 <;> by_cases hb1 : b > 1095
  · simp [ha1, hb1]
  · omega
  · by_cases ha2 : a = 1095 <;> simp [ha1, hb1, ha2]
  · by_cases ha2 : a = 1095 <;> by_cases hb2 : b = 1095 <;> simp [ha1, hb1, ha2, hb2] <;> omega

/-- Theorem 5 (Monotonicity of Fixed-Term Execution Limitation, Art. 99 Abs. 1):
    A longer pronounced prison sentence never produces a shorter execution
    limitation period. -/
theorem execution_prison_monotone (a b : Nat) (h : a ≤ b) :
    executionLimitationYears (.prison a) ≤ executionLimitationYears (.prison b) := by
  simp only [executionLimitationYears, tenYearsDays, fiveYearsDays, oneYearDays]
  by_cases ha1 : a ≥ 3650 <;> by_cases hb1 : b ≥ 3650 <;> simp [ha1, hb1] <;> try omega
  · by_cases ha2 : a ≥ 1825 <;> simp [ha2]
    by_cases ha3 : a > 365 <;> simp [ha3]
  · by_cases ha2 : a ≥ 1825 <;> by_cases hb2 : b ≥ 1825 <;> simp [ha2, hb2] <;> try omega
    · by_cases ha3 : a > 365 <;> simp [ha3]
    · by_cases ha3 : a > 365 <;> by_cases hb3 : b > 365 <;> simp [ha3, hb3] <;> omega

/-- Theorem 6 (Asperationsprinzip Cap Preservation, Art. 49 Abs. 1 & Art. 40 Abs. 2):
    For any valid statutory prison maximum `m <= 20 years`, the combined concurrence
    ceiling is at least `m` and never exceeds the 20-year statutory genre cap. -/
theorem asperation_prison_bounds (m : Nat) (h : m ≤ maxPrisonDays) :
    m ≤ asperationPrisonMax m ∧ asperationPrisonMax m ≤ maxPrisonDays := by
  simp only [asperationPrisonMax, maxPrisonDays] at *
  omega

/-- Theorem 7 (Asperationsprinzip Monetary Cap Preservation, Art. 49 Abs. 1 & Art. 34 Abs. 1):
    For any valid monetary-penalty maximum `u <= 180 Tagessätze`, the combined
    concurrence ceiling is at least `u` and never exceeds 180 Tagessätze. -/
theorem asperation_monetary_bounds (u : Nat) (h : u ≤ maxFineUnits) :
    u ≤ asperationMonetaryMax u ∧ asperationMonetaryMax u ≤ maxFineUnits := by
  simp only [asperationMonetaryMax, maxFineUnits] at *
  omega

/-- Theorem 8 (Imprescriptible Crimes Override All Tiers, Art. 101 StGB):
    Any offence flagged under Art. 101 StGB has no prosecution limitation period (`none`). -/
theorem imprescriptible_has_no_limit (p : Penalty) :
    prosecutionLimitationYears p true = none := by
  rfl

end SwissStgb2026
