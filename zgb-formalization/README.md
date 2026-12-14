# 2026 Swiss Inheritance & Forced Heirship (`ZGB`, `SR 210`, Art. 457–473) — Lean 4 Formalization

Executable Lean 4 specification and formal verification of Swiss statutory intestate succession and post-2023 forced heirship (*Erbrechtsrevision*), verified against the active `2026-07-01` Fedlex consolidation of `SR 210`.

## Proven Properties (`lean/ZgbInheritance.lean`, zero `sorry`)

1. **`statutory_shares_sum_to_100` (`Art. 457–466`):** Statutory intestate shares always sum to exactly `8/8` (`100%`) across all family configurations (including Canton/Municipality escheat under `Art. 466`).
2. **`forced_shares_at_most_half` & `disposable_quota_at_least_half` (`Art. 470–472`):** Post-2023 reform, total forced heirship never exceeds `50%`, so the testator always retains a freely disposable quota of at least `50%`.
3. **`parents_have_no_forced_share` (`Art. 470 Abs. 1`):** Parents hold `0` forced share under active 2026 law.
4. **`spouse_excludes_grandparents` (`Art. 462 Ziff. 3`):** Surviving spouse excludes the grandparental parentela.
5. **`art472_divorce_cliff_with_children` & `art472_divorce_cliff_no_children` (`Art. 472`):** Formally proves the pending-divorce cliff — without a will, the spouse still inherits `50%–100%` intestate, whereas a will drops the spouse's forced share to `0%` (and doubles children's forced share from `25%` to `50%`).
6. **`blended_family_bars_art473` (`Art. 473 Abs. 1`):** Proves that any non-common child bars full-share spousal usufruct.
7. **`per_stirpes_conservation` (`Art. 457 Abs. 3`):** Proves exact conservation under per-stirpes branch subdivision.
