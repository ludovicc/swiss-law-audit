# 2026 Swiss Criminal Sentencing & Limitation Periods (`StGB`, `SR 311.0`) — Lean 4 Formalization

Executable Lean 4 specification and boundary/cliff verification of Swiss criminal offence classification, concurrence (*Asperationsprinzip*), and prosecution/execution statutes of limitations, verified against the active `2026-11-01` Fedlex consolidation of `SR 311.0` (`Art. 10, 34, 40, 49, 97, 99, 101, 103, 106, 109`).

## Proven Properties (`lean/StgbSentencing.lean`, zero `sorry`)

1. **`felony_boundary_exact` (`Art. 10`, `Art. 103`):** Exact gap-free tripartite partition into `Übertretung`, `Vergehen` (`≤ 3 years`), and `Verbrechen` (`> 3 years`).
2. **`prosecution_three_year_double_cliff` (`Art. 97 Abs. 1 lit. b–d`):** Proves the double discontinuity at the 3-year statutory ceiling: `1,094 days → 7 yrs`, `1,095 days (3 yrs) → 10 yrs` (`+3 yrs`), `1,096 days → 15 yrs` (`+5 yrs`, and flips `Vergehen → Verbrechen`).
3. **`execution_one_year_cliff_triples` (`Art. 99 Abs. 1 lit. d–e`):** Proves that **1 single extra day** of pronounced imprisonment above 1 year (`365 → 366 days`) **triples** the execution limitation period from **5 years to 15 years** (`+10 years`).
4. **`prosecution_prison_monotone` & `execution_prison_monotone`:** Universally proves monotonicity across all fixed-term prison durations (no hidden inversions).
5. **`asperation_prison_bounds` & `asperation_monetary_bounds` (`Art. 49 Abs. 1`, `Art. 34`, `Art. 40`):** Universally proves that concurrence (`+50%`) never violates the `20-year` prison cap or `180-Tagessätze` monetary cap.
6. **`imprescriptible_has_no_limit` (`Art. 101`):** Imprescriptible crimes override all finite limitation tiers.
