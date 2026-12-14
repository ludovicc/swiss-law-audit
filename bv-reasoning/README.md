# Swiss Constitutional & Doctrinal Legal Reasoning (`Art. 36 & 49 BV`, `Art. 14 PublG`) — Lean 4 Route C Module

Pure-Lean-4 doctrinal reasoning framework (**Route C** on `lean-law-map`) formalizing Swiss deontic norm conflicts, constitutional hierarchy, defeasible conflict resolution, fundamental-rights restrictions, and equal-authenticity multilingual doctrine.

## Proven Properties (`lean/SwissLegalReasoning.lean`)

1. **Deontic Conflict Logic (`modalitiesConflict_irrefl`, `modalitiesConflict_symm`):** Models `Obligation`, `Permission`, and `Prohibition` directly in Lean's type system.
2. **Federal Supremacy (`art49_federal_supremacy`, `Art. 49 Abs. 1 BV`):** Universally proves *Bundesrecht bricht kantonales Recht* — any federal norm strictly overrides any cantonal or municipal norm regardless of specificity or enactment date.
3. **Cycle-Free Defeasible Resolution (`overrides_asymm`, `lex_specialis_beats_lex_posterior`):** Proves `lex superior > lex specialis > lex posterior` is strictly asymmetric (no contradictory mutual overrides).
4. **Fundamental Rights Restriction Test (`art36_core_essence_inviolable`, `art36_severe_needs_formal_statute`, `Art. 36 BV`):** Proves that violating the core essence (*Kerngehalt*, `Art. 36 Abs. 4 BV`) is never curable by any public interest or emergency clause, and severe non-emergency restrictions require a formal statute.
5. **Equal-Authenticity Multilingual Doctrine (`art14_publg_multilingual_flip_unresolvable`, `sr_742_161_art47_requires_teleological_resolution`, `Art. 14 Abs. 1 PublG`):** Proves that because DE, FR, and IT share identical rank, specificity, and date, a modal flip (such as `SR 742.161` Art. 47) is formally unresolvable by hierarchy alone and requires teleological interpretation.
