/-
  CompanyCore.lean
  Generic proof core for a company compliance layer over Swiss law.

  Method (see company/README.md):
  - facts: a typed Company structure, never strings;
  - obligations: Rule values carrying a Condition, override edges and a
    Provenance record (act, article, paragraph, version, source hash, quote);
  - decision: decide filters the applicable rules and returns Obligations;
  - assurance: general theorems about holds, decide and the registry,
    plus boundary pairs for every numeric threshold;
  - evidence: Provenance.complete and registrySound, checked on the
    generated act data with `by decide`;
  - judgment: the review level of an act is registry data, never a claim
    made in Lean.

  Core Lean only, no Mathlib.
-/

namespace Company

/-- Legal form of the company. -/
inductive LegalForm where
  | soleProprietorship
  | partnership
  | limitedLiability
  | corporation
  | association
  | foundation
  deriving DecidableEq, Repr

/-- Sector, kept coarse: it only gates sector-specific duties. -/
inductive Sector where
  | all
  | financial
  | health
  | retail
  | industry
  | services
  | construction
  | hospitality
  deriving DecidableEq, Repr

/-- The facts the rules may depend on. Every field is typed; there is no
    string atom and no free-form fact. Add a field only with the rule that
    needs it. -/
structure Company where
  legalForm : LegalForm := .corporation
  sector : Sector := .services
  employees : Nat := 0
  annualTurnoverChf : Nat := 0
  processesPersonalData : Bool := false
  usesProcessor : Bool := false
  lowProcessingRisk : Bool := false
  collectsDataDirectly : Bool := true
  usesAutomatedDecisions : Bool := false
  highRiskProcessing : Bool := false
  reportableBreach : Bool := false
  receivedAccessRequest : Bool := false
  isListed : Bool := false
  controlsOtherCompanies : Bool := false
  hasAudit : Bool := false
  deriving DecidableEq, Repr

/-- A condition over Company facts. The constructors are the whole
    vocabulary: a rule cannot test anything that is not here. -/
inductive Condition where
  | always
  | employeesAtLeast (n : Nat)
  | turnoverAtLeast (n : Nat)
  | legalFormIs (f : LegalForm)
  | legalPerson
  | sectorIs (s : Sector)
  | processesPersonalData
  | usesProcessor
  | lowProcessingRisk
  | collectsDataDirectly
  | usesAutomatedDecisions
  | highRiskProcessing
  | reportableBreach
  | receivedAccessRequest
  | isListed
  | controlsOtherCompanies
  | hasAudit
  | and (a b : Condition)
  | or (a b : Condition)
  | not (a : Condition)
  deriving DecidableEq, Repr

/-- Evaluation of a condition against a company's facts. -/
def Condition.holds : Condition → Company → Bool
  | .always, _ => true
  | .employeesAtLeast n, c => decide (n ≤ c.employees)
  | .turnoverAtLeast n, c => decide (n ≤ c.annualTurnoverChf)
  | .legalFormIs f, c => c.legalForm == f
  | .legalPerson, c =>
    match c.legalForm with
    | .corporation | .limitedLiability | .association | .foundation => true
    | .soleProprietorship | .partnership => false
  | .sectorIs s, c => c.sector == s
  | .processesPersonalData, c => c.processesPersonalData
  | .usesProcessor, c => c.usesProcessor
  | .lowProcessingRisk, c => c.lowProcessingRisk
  | .collectsDataDirectly, c => c.collectsDataDirectly
  | .usesAutomatedDecisions, c => c.usesAutomatedDecisions
  | .highRiskProcessing, c => c.highRiskProcessing
  | .reportableBreach, c => c.reportableBreach
  | .receivedAccessRequest, c => c.receivedAccessRequest
  | .isListed, c => c.isListed
  | .controlsOtherCompanies, c => c.controlsOtherCompanies
  | .hasAudit, c => c.hasAudit
  | .and a b, c => a.holds c && b.holds c
  | .or a b, c => a.holds c || b.holds c
  | .not a, c => !a.holds c

@[simp] theorem holds_always (c : Company) : Condition.always.holds c = true := rfl

@[simp] theorem holds_and (a b : Condition) (c : Company) :
    (Condition.and a b).holds c = (a.holds c && b.holds c) := rfl

@[simp] theorem holds_or (a b : Condition) (c : Company) :
    (Condition.or a b).holds c = (a.holds c || b.holds c) := rfl

@[simp] theorem holds_not (a : Condition) (c : Company) :
    (Condition.not a).holds c = !a.holds c := rfl

/-- The exact meaning of a headcount threshold: this is the property the
    boundary theorems below use. -/
theorem employeesAtLeast_iff (n : Nat) (c : Company) :
    (Condition.employeesAtLeast n).holds c = true ↔ n ≤ c.employees := by
  simp [Condition.holds]

/-- The exact meaning of a turnover threshold. -/
theorem turnoverAtLeast_iff (n : Nat) (c : Company) :
    (Condition.turnoverAtLeast n).holds c = true ↔ n ≤ c.annualTurnoverChf := by
  simp [Condition.holds]

/-- Boundary pair, accepted side: exactly n employees satisfies "at least n". -/
theorem employeesAtLeast_at (n : Nat) (c : Company) :
    (Condition.employeesAtLeast n).holds { c with employees := n } = true := by
  simp [Condition.holds]

/-- Boundary pair, refused side: n - 1 employees does not satisfy "at least n".
    Both sides are needed: a one-sided proof also passes with the comparison
    flipped. -/
theorem employeesAtLeast_below (n : Nat) (hn : 0 < n) (c : Company) :
    (Condition.employeesAtLeast n).holds { c with employees := n - 1 } = false := by
  have h : ¬ n ≤ n - 1 := by omega
  simp [Condition.holds, h]

/-- Weakening: a lower "at least" threshold follows from a higher one. -/
theorem employeesAtLeast_weaken {n m : Nat} (h : n ≤ m) (c : Company)
    (hc : (Condition.employeesAtLeast m).holds c = true) :
    (Condition.employeesAtLeast n).holds c = true := by
  rw [employeesAtLeast_iff] at hc ⊢
  omega

/-- Boundary pair, accepted side: exactly n turnover satisfies "at least n". -/
theorem turnoverAtLeast_at (n : Nat) (c : Company) :
    (Condition.turnoverAtLeast n).holds { c with annualTurnoverChf := n } = true := by
  simp [Condition.holds]

/-- Boundary pair, refused side: n - 1 turnover does not satisfy "at least n". -/
theorem turnoverAtLeast_below (n : Nat) (hn : 0 < n) (c : Company) :
    (Condition.turnoverAtLeast n).holds { c with annualTurnoverChf := n - 1 } = false := by
  have h : ¬ n ≤ n - 1 := by omega
  simp [Condition.holds, h]

/-- A conjunction can only be true when both parts are. -/
theorem holds_and_elim {a b : Condition} {c : Company}
    (h : (Condition.and a b).holds c = true) : a.holds c = true ∧ b.holds c = true := by
  simpa using h

/-- A disjunction is false only when both parts are. -/
theorem holds_or_elim {a b : Condition} {c : Company}
    (h : (Condition.or a b).holds c = false) : a.holds c = false ∧ b.holds c = false := by
  simpa using h

/-- The kind of norm a provision states. The first seven follow the rule shape
    of lean-canadian-law; gate and saving are the extensions its pilot found
    necessary and are kept here for the same reason. -/
inductive NormKind where
  | duty
  | prohibition
  | permission
  | power
  | definition
  | penalty
  | exemption
  | gate
  | saving
  deriving DecidableEq, Repr

/-- How one provision relates to another. Edges, not deletions: the overridden
    rule keeps its own record. -/
inductive OverrideKind where
  | exception
  | specialis
  | generalis
  | posterior
  | saving
  deriving DecidableEq, Repr

structure Override where
  target : String
  kind : OverrideKind
  note : String := ""
  deriving DecidableEq, Repr

/-- What the rule asks of the company. `openEnded` is the honest escape hatch:
    a duty that a machine cannot settle must escalate, not be guessed. -/
inductive Requirement where
  | action (what : String)
  | deadlineDays (days : Nat)
  | deadlineMonths (months : Nat)
  | threshold (amountChf : Nat)
  | calculation (formula : String)
  | openEnded (why : String)
  | none
  deriving DecidableEq, Repr

def Requirement.isOpenEnded : Requirement → Bool
  | .openEnded _ => true
  | _ => false

/-- Evidence for one rule: where it comes from, in which version, and the
    verbatim words it rests on. `sourceSha` is the sha256 of the official XML
    of that version, recorded in company/registry/sources.json. -/
structure Provenance where
  sr : String
  article : String
  paragraph : String := ""
  version : String
  sourceSha : String
  quote : String
  deriving DecidableEq, Repr

def Provenance.complete (p : Provenance) : Bool :=
  p.sr != "" && p.article != "" && p.version != "" && p.sourceSha != "" && p.quote != ""

/-- One encoded provision. -/
structure Rule where
  id : String
  kind : NormKind
  actor : String
  statement : String
  appliesWhen : Condition
  overrides : List Override := []
  requirement : Requirement
  provenance : Provenance
  deriving DecidableEq, Repr

def Rule.applicable (r : Rule) (c : Company) : Bool := r.appliesWhen.holds c

/-- What the company is actually asked to do, with its source article and the
    exact version and hash it was read from (the audit trail of a decision). -/
structure Obligation where
  ruleId : String
  kind : NormKind
  statement : String
  sr : String
  article : String
  version : String
  sourceSha : String
  requirement : Requirement
  escalate : Bool
  deriving DecidableEq, Repr

/-- The decision engine: keep the rules whose condition holds, in rule order. -/
def decide (rules : List Rule) (c : Company) : List Obligation :=
  rules.filterMap fun r =>
    if r.applicable c then
      some
        { ruleId := r.id
          kind := r.kind
          statement := r.statement
          sr := r.provenance.sr
          article := r.provenance.article
          version := r.provenance.version
          sourceSha := r.provenance.sourceSha
          requirement := r.requirement
          escalate := r.requirement.isOpenEnded }
    else
      none

@[simp] theorem decide_nil (c : Company) : decide [] c = [] := rfl

/-- One applicable rule yields exactly one obligation, with its id. -/
theorem decide_single (r : Rule) (c : Company) (h : r.applicable c = true) :
    (decide [r] c).map (fun o => o.ruleId) = [r.id] := by
  simp [decide, h]

/-- One inapplicable rule yields nothing. -/
theorem decide_single_not (r : Rule) (c : Company) (h : r.applicable c = false) :
    decide [r] c = [] := by
  simp [decide, h]

/-- Everything decided comes from some rule that applies. -/
theorem mem_decide {o : Obligation} {rules : List Rule} {c : Company}
    (h : o ∈ decide rules c) : ∃ r, r ∈ rules ∧ r.applicable c = true ∧ o.ruleId = r.id := by
  unfold decide at h
  rw [List.mem_filterMap] at h
  obtain ⟨r, hr, hsome⟩ := h
  split at hsome
  · rename_i happ
    simp only [Option.some.injEq] at hsome
    exact ⟨r, hr, happ, by rw [← hsome]⟩
  · simp at hsome

/-- No rule produces two obligations: the engine keeps the rules' order and
    emits at most one obligation per rule. -/
theorem decide_length_le (rules : List Rule) (c : Company) :
    (decide rules c).length ≤ rules.length := by
  unfold decide
  exact List.length_filterMap_le _ rules

/-- Coverage status of one article in an act. -/
inductive CoverageStatus where
  | covered
  | partly
  | notModelled
  deriving DecidableEq, Repr

structure ArticleEntry where
  article : String
  status : CoverageStatus
  deriving DecidableEq, Repr

/-- The ledger of one act: what is modelled, from which version, with which
    source hash. Generated from company/acts/*.json and sources.json. -/
structure ActRegistry where
  sr : String
  title : String
  version : String
  sourceSha : String
  articles : List ArticleEntry
  deriving DecidableEq, Repr

/-- An article is usable as evidence when it is covered or partly covered. -/
def ActRegistry.covers (reg : ActRegistry) (article : String) : Bool :=
  reg.articles.any fun a => a.article == article && a.status != .notModelled

/-- Every rule's provenance must land on a modelled article of a registered act. -/
def registrySound (regs : List ActRegistry) (rules : List Rule) : Bool :=
  rules.all fun r =>
    regs.any fun reg => reg.sr == r.provenance.sr && reg.covers r.provenance.article

/-- Every override edge names a rule that exists in the same list. -/
def overridesResolve (rules : List Rule) : Bool :=
  rules.all fun r => r.overrides.all fun o => rules.any fun t => t.id == o.target

/-- Every rule carries complete provenance. -/
def rulesProvenanced (rules : List Rule) : Bool :=
  rules.all fun r => r.provenance.complete

/-- Rule ids are unique. -/
def rulesHaveUniqueIds (rules : List Rule) : Bool :=
  (rules.map (fun r => r.id)).Nodup

/-- Escalation is exactly the open-ended requirement, nothing else. -/
theorem escalate_iff (rules : List Rule) (c : Company) {o : Obligation}
    (h : o ∈ decide rules c) : o.escalate = true ↔ o.requirement.isOpenEnded = true := by
  unfold decide at h
  rw [List.mem_filterMap] at h
  obtain ⟨r, _, hsome⟩ := h
  split at hsome
  · simp only [Option.some.injEq] at hsome
    subst hsome
    simp [Requirement.isOpenEnded]
  · simp at hsome

end Company
