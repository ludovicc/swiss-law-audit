/-
  Company/Core.lean
  Generic proof core for a Swiss-law guidance layer over companies and individuals.

  Method (see company/README.md):
  - facts: typed Company and Individual structures, never strings;
  - obligations: Rule values carrying a SubjectKind, a Condition, override
    edges and a Provenance record (act, article, paragraph, version, source
    hash, quote);
  - decision: decide filters the applicable rules and returns Obligations;
  - assurance: general theorems about holds, decide and the registry, plus
    boundary pairs for every numeric threshold;
  - evidence: Provenance.complete and registrySound, checked on the generated
    act data with `by decide`;
  - judgment: the review level of an act is registry data, never a claim made
    in Lean, and an open-ended requirement escalates instead of being guessed.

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

/-- The company facts the rules may depend on. Every field is typed; there is
    no string atom and no free-form fact. -/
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
  transfersAbroad : Bool := false
  consultedAdvisor : Bool := false
  solvencyThreatened : Bool := false
  hasBonds : Bool := false
  officeOrTechnicalStaff : Bool := false
  nightWork : Bool := false
  continuousOperation : Bool := false
  payEquityExempt : Bool := false
  payEquityEstablished : Bool := false
  vatRegistered : Bool := false
  issuesInvoices : Bool := false
  hasInputTax : Bool := false
  acquiresForeignServices : Bool := false
  importsGoods : Bool := false
  financialIntermediary : Bool := false
  suspiciousTransaction : Bool := false
  unusualTransaction : Bool := false
  hasBvgLiableEmployees : Bool := false
  deriving DecidableEq, Repr

/-- The individual facts the rules may depend on. One person in several roles
    (data subject, employee, tenant, taxpayer), each fact typed. -/
structure Individual where
  age : Nat := 18
  employed : Bool := false
  workIncapacity : Bool := false
  dataProcessed : Bool := false
  automatedDecision : Bool := false
  requestedAccess : Bool := false
  yearsOfService : Nat := 0
  portabilityRequest : Bool := false
  inaccurateData : Bool := false
  accuracyDisputed : Bool := false
  tenant : Bool := false
  familyDuties : Bool := false
  discriminationVictim : Bool := false
  harassmentVictim : Bool := false
  applicationRejected : Bool := false
  dismissalAfterComplaint : Bool := false
  swissResident : Bool := true
  hasHealthInsurance : Bool := true
  needsMedicalTreatment : Bool := false
  modestMeans : Bool := false
  deriving DecidableEq, Repr

/-- Procedure facts: a party role that a company and an individual can both
    hold. Kept apart from the entity facts so a procedural rule never has to be
    duplicated per entity type. -/
structure Party where
  hasRepresentative : Bool := false
  rulingReceived : Bool := false
  deadlineMissed : Bool := false
  restorationRequested : Bool := false
  filesRequested : Bool := false
  debtor : Bool := false
  creditor : Bool := false
  objectionFiled : Bool := false
  wageEarner : Bool := false
  deriving DecidableEq, Repr

/-- One subject of guidance: a company, an individual, a party to a procedure,
    or several of these facts at once. -/
structure Facts where
  company : Option Company := none
  individual : Option Individual := none
  party : Option Party := none
  deriving DecidableEq, Repr

def companyFacts (c : Company) : Facts := { company := some c }

def individualFacts (p : Individual) : Facts := { individual := some p }

def partyFacts (p : Party) : Facts := { party := some p }

/-- Evaluate a company predicate, false when no company facts are present. -/
def inCompany (p : Company → Bool) (f : Facts) : Bool :=
  match f.company with
  | some c => p c
  | none => false

/-- Evaluate an individual predicate, false when no individual facts are present. -/
def inIndividual (p : Individual → Bool) (f : Facts) : Bool :=
  match f.individual with
  | some i => p i
  | none => false

/-- Evaluate a party predicate, false when no party facts are present. -/
def inParty (p : Party → Bool) (f : Facts) : Bool :=
  match f.party with
  | some x => p x
  | none => false

/-- A condition over Facts. The constructors are the whole vocabulary: a rule
    cannot test anything that is not here. -/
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
  | transfersAbroad
  | consultedAdvisor
  | solvencyThreatened
  | hasBonds
  | officeOrTechnicalStaff
  | nightWork
  | continuousOperation
  | payEquityExempt
  | payEquityEstablished
  | vatRegistered
  | issuesInvoices
  | hasInputTax
  | acquiresForeignServices
  | importsGoods
  | financialIntermediary
  | suspiciousTransaction
  | unusualTransaction
  | hasBvgLiableEmployees
  | ageAtLeast (n : Nat)
  | employed
  | workIncapacity
  | dataProcessed
  | automatedDecision
  | requestedAccess
  | yearsOfServiceAtLeast (n : Nat)
  | portabilityRequest
  | inaccurateData
  | accuracyDisputed
  | tenant
  | familyDuties
  | discriminationVictim
  | harassmentVictim
  | applicationRejected
  | dismissalAfterComplaint
  | isParty
  | hasRepresentative
  | rulingReceived
  | deadlineMissed
  | restorationRequested
  | filesRequested
  | debtor
  | creditor
  | objectionFiled
  | wageEarner
  | swissResident
  | hasHealthInsurance
  | needsMedicalTreatment
  | modestMeans
  | and (a b : Condition)
  | or (a b : Condition)
  | not (a : Condition)
  deriving DecidableEq, Repr

/-- Evaluation of a condition against the facts. A company atom is false when
    only individual facts are given, and conversely. -/
def Condition.holds : Condition → Facts → Bool
  | .always, _ => true
  | .employeesAtLeast n, f => inCompany (fun c => decide (n ≤ c.employees)) f
  | .turnoverAtLeast n, f => inCompany (fun c => decide (n ≤ c.annualTurnoverChf)) f
  | .legalFormIs lf, f => inCompany (fun c => c.legalForm == lf) f
  | .legalPerson, f =>
    inCompany (fun c =>
      match c.legalForm with
      | .corporation | .limitedLiability | .association | .foundation => true
      | .soleProprietorship | .partnership => false) f
  | .sectorIs s, f => inCompany (fun c => c.sector == s) f
  | .processesPersonalData, f => inCompany (fun c => c.processesPersonalData) f
  | .usesProcessor, f => inCompany (fun c => c.usesProcessor) f
  | .lowProcessingRisk, f => inCompany (fun c => c.lowProcessingRisk) f
  | .collectsDataDirectly, f => inCompany (fun c => c.collectsDataDirectly) f
  | .usesAutomatedDecisions, f => inCompany (fun c => c.usesAutomatedDecisions) f
  | .highRiskProcessing, f => inCompany (fun c => c.highRiskProcessing) f
  | .reportableBreach, f => inCompany (fun c => c.reportableBreach) f
  | .receivedAccessRequest, f => inCompany (fun c => c.receivedAccessRequest) f
  | .isListed, f => inCompany (fun c => c.isListed) f
  | .controlsOtherCompanies, f => inCompany (fun c => c.controlsOtherCompanies) f
  | .hasAudit, f => inCompany (fun c => c.hasAudit) f
  | .transfersAbroad, f => inCompany (fun c => c.transfersAbroad) f
  | .consultedAdvisor, f => inCompany (fun c => c.consultedAdvisor) f
  | .solvencyThreatened, f => inCompany (fun c => c.solvencyThreatened) f
  | .hasBonds, f => inCompany (fun c => c.hasBonds) f
  | .officeOrTechnicalStaff, f => inCompany (fun c => c.officeOrTechnicalStaff) f
  | .nightWork, f => inCompany (fun c => c.nightWork) f
  | .continuousOperation, f => inCompany (fun c => c.continuousOperation) f
  | .payEquityExempt, f => inCompany (fun c => c.payEquityExempt) f
  | .payEquityEstablished, f => inCompany (fun c => c.payEquityEstablished) f
  | .vatRegistered, f => inCompany (fun c => c.vatRegistered) f
  | .issuesInvoices, f => inCompany (fun c => c.issuesInvoices) f
  | .hasInputTax, f => inCompany (fun c => c.hasInputTax) f
  | .acquiresForeignServices, f => inCompany (fun c => c.acquiresForeignServices) f
  | .importsGoods, f => inCompany (fun c => c.importsGoods) f
  | .financialIntermediary, f => inCompany (fun c => c.financialIntermediary) f
  | .suspiciousTransaction, f => inCompany (fun c => c.suspiciousTransaction) f
  | .unusualTransaction, f => inCompany (fun c => c.unusualTransaction) f
  | .hasBvgLiableEmployees, f => inCompany (fun c => c.hasBvgLiableEmployees) f
  | .ageAtLeast n, f => inIndividual (fun p => decide (n ≤ p.age)) f
  | .employed, f => inIndividual (fun p => p.employed) f
  | .workIncapacity, f => inIndividual (fun p => p.workIncapacity) f
  | .dataProcessed, f => inIndividual (fun p => p.dataProcessed) f
  | .automatedDecision, f => inIndividual (fun p => p.automatedDecision) f
  | .requestedAccess, f => inIndividual (fun p => p.requestedAccess) f
  | .yearsOfServiceAtLeast n, f => inIndividual (fun p => decide (n ≤ p.yearsOfService)) f
  | .portabilityRequest, f => inIndividual (fun p => p.portabilityRequest) f
  | .inaccurateData, f => inIndividual (fun p => p.inaccurateData) f
  | .accuracyDisputed, f => inIndividual (fun p => p.accuracyDisputed) f
  | .tenant, f => inIndividual (fun p => p.tenant) f
  | .familyDuties, f => inIndividual (fun p => p.familyDuties) f
  | .discriminationVictim, f => inIndividual (fun p => p.discriminationVictim) f
  | .harassmentVictim, f => inIndividual (fun p => p.harassmentVictim) f
  | .applicationRejected, f => inIndividual (fun p => p.applicationRejected) f
  | .dismissalAfterComplaint, f => inIndividual (fun p => p.dismissalAfterComplaint) f
  | .isParty, f => f.party.isSome
  | .hasRepresentative, f => inParty (fun p => p.hasRepresentative) f
  | .rulingReceived, f => inParty (fun p => p.rulingReceived) f
  | .deadlineMissed, f => inParty (fun p => p.deadlineMissed) f
  | .restorationRequested, f => inParty (fun p => p.restorationRequested) f
  | .filesRequested, f => inParty (fun p => p.filesRequested) f
  | .debtor, f => inParty (fun p => p.debtor) f
  | .creditor, f => inParty (fun p => p.creditor) f
  | .objectionFiled, f => inParty (fun p => p.objectionFiled) f
  | .wageEarner, f => inParty (fun p => p.wageEarner) f
  | .swissResident, f => inIndividual (fun p => p.swissResident) f
  | .hasHealthInsurance, f => inIndividual (fun p => p.hasHealthInsurance) f
  | .needsMedicalTreatment, f => inIndividual (fun p => p.needsMedicalTreatment) f
  | .modestMeans, f => inIndividual (fun p => p.modestMeans) f
  | .and a b, f => a.holds f && b.holds f
  | .or a b, f => a.holds f || b.holds f
  | .not a, f => !a.holds f

@[simp] theorem holds_always (f : Facts) : Condition.always.holds f = true := rfl

@[simp] theorem holds_and (a b : Condition) (f : Facts) :
    (Condition.and a b).holds f = (a.holds f && b.holds f) := rfl

@[simp] theorem holds_or (a b : Condition) (f : Facts) :
    (Condition.or a b).holds f = (a.holds f || b.holds f) := rfl

@[simp] theorem holds_not (a : Condition) (f : Facts) :
    (Condition.not a).holds f = !a.holds f := rfl

/-- A company atom is false when only individual facts are given. -/
theorem company_atom_false_for_individual (p : Individual) :
    Condition.processesPersonalData.holds (individualFacts p) = false := rfl

/-- An individual atom is false when only company facts are given. -/
theorem individual_atom_false_for_company (c : Company) :
    Condition.employed.holds (companyFacts c) = false := rfl

/-- A party atom is false when no party facts are given. -/
theorem party_atom_false_for_company (c : Company) :
    Condition.rulingReceived.holds (companyFacts c) = false := rfl

/-- The exact meaning of a headcount threshold. -/
theorem employeesAtLeast_iff (n : Nat) (c : Company) :
    (Condition.employeesAtLeast n).holds (companyFacts c) = true ↔ n ≤ c.employees := by
  simp [Condition.holds, companyFacts, inCompany]

/-- The exact meaning of a turnover threshold. -/
theorem turnoverAtLeast_iff (n : Nat) (c : Company) :
    (Condition.turnoverAtLeast n).holds (companyFacts c) = true ↔ n ≤ c.annualTurnoverChf := by
  simp [Condition.holds, companyFacts, inCompany]

/-- The exact meaning of an age threshold. -/
theorem ageAtLeast_iff (n : Nat) (p : Individual) :
    (Condition.ageAtLeast n).holds (individualFacts p) = true ↔ n ≤ p.age := by
  simp [Condition.holds, individualFacts, inIndividual]

/-- Boundary pair, accepted side: exactly n employees satisfies "at least n". -/
theorem employeesAtLeast_at (n : Nat) (c : Company) :
    (Condition.employeesAtLeast n).holds (companyFacts { c with employees := n }) = true := by
  simp [Condition.holds, companyFacts, inCompany]

/-- Boundary pair, refused side: n - 1 employees does not satisfy "at least n".
    Both sides are needed: a one-sided proof also passes with the comparison
    flipped. -/
theorem employeesAtLeast_below (n : Nat) (hn : 0 < n) (c : Company) :
    (Condition.employeesAtLeast n).holds (companyFacts { c with employees := n - 1 }) = false := by
  have h : ¬ n ≤ n - 1 := by omega
  simp [Condition.holds, companyFacts, inCompany, h]

/-- Boundary pair, accepted side: exactly n turnover satisfies "at least n". -/
theorem turnoverAtLeast_at (n : Nat) (c : Company) :
    (Condition.turnoverAtLeast n).holds (companyFacts { c with annualTurnoverChf := n }) = true := by
  simp [Condition.holds, companyFacts, inCompany]

/-- Boundary pair, refused side: n - 1 turnover does not satisfy "at least n". -/
theorem turnoverAtLeast_below (n : Nat) (hn : 0 < n) (c : Company) :
    (Condition.turnoverAtLeast n).holds (companyFacts { c with annualTurnoverChf := n - 1 }) = false := by
  have h : ¬ n ≤ n - 1 := by omega
  simp [Condition.holds, companyFacts, inCompany, h]

/-- Boundary pair, accepted side for an age threshold. -/
theorem ageAtLeast_at (n : Nat) (p : Individual) :
    (Condition.ageAtLeast n).holds (individualFacts { p with age := n }) = true := by
  simp [Condition.holds, individualFacts, inIndividual]

/-- Boundary pair, refused side for an age threshold. -/
theorem ageAtLeast_below (n : Nat) (hn : 0 < n) (p : Individual) :
    (Condition.ageAtLeast n).holds (individualFacts { p with age := n - 1 }) = false := by
  have h : ¬ n ≤ n - 1 := by omega
  simp [Condition.holds, individualFacts, inIndividual, h]

/-- The exact meaning of a years-of-service threshold. -/
theorem yearsOfServiceAtLeast_iff (n : Nat) (p : Individual) :
    (Condition.yearsOfServiceAtLeast n).holds (individualFacts p) = true ↔ n ≤ p.yearsOfService := by
  simp [Condition.holds, individualFacts, inIndividual]

/-- Boundary pair, accepted side for a years-of-service threshold. -/
theorem yearsOfServiceAtLeast_at (n : Nat) (p : Individual) :
    (Condition.yearsOfServiceAtLeast n).holds (individualFacts { p with yearsOfService := n }) = true := by
  simp [Condition.holds, individualFacts, inIndividual]

/-- Boundary pair, refused side for a years-of-service threshold. -/
theorem yearsOfServiceAtLeast_below (n : Nat) (hn : 0 < n) (p : Individual) :
    (Condition.yearsOfServiceAtLeast n).holds (individualFacts { p with yearsOfService := n - 1 }) = false := by
  have h : ¬ n ≤ n - 1 := by omega
  simp [Condition.holds, individualFacts, inIndividual, h]

/-- Weakening: a lower "at least" threshold follows from a higher one. -/
theorem employeesAtLeast_weaken {n m : Nat} (h : n ≤ m) (c : Company)
    (hc : (Condition.employeesAtLeast m).holds (companyFacts c) = true) :
    (Condition.employeesAtLeast n).holds (companyFacts c) = true := by
  rw [employeesAtLeast_iff] at hc ⊢
  omega

/-- A conjunction can only be true when both parts are. -/
theorem holds_and_elim {a b : Condition} {f : Facts}
    (h : (Condition.and a b).holds f = true) : a.holds f = true ∧ b.holds f = true := by
  simpa using h

/-- A disjunction is false only when both parts are. -/
theorem holds_or_elim {a b : Condition} {f : Facts}
    (h : (Condition.or a b).holds f = false) : a.holds f = false ∧ b.holds f = false := by
  simpa using h

/-- The subject a rule addresses. Kept in the rule so a decision says who it is
    for, and so the generator can refuse a rule that mixes vocabularies. -/
inductive SubjectKind where
  | company
  | individual
  | party
  deriving DecidableEq, Repr

/-- The kind of norm a provision states. -/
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

/-- How one provision relates to another. Edges, not deletions. -/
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

/-- What the rule asks of the subject. `openEnded` is the honest escape hatch:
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
  subject : SubjectKind
  kind : NormKind
  actor : String
  statement : String
  appliesWhen : Condition
  overrides : List Override := []
  requirement : Requirement
  provenance : Provenance
  deriving DecidableEq, Repr

/-- A rule only sees facts of its own subject: a company rule needs company
    facts even when its condition is a negation. -/
def Rule.subjectPresent (r : Rule) (f : Facts) : Bool :=
  match r.subject with
  | .company => f.company.isSome
  | .individual => f.individual.isSome
  | .party => f.party.isSome

def Rule.applicable (r : Rule) (f : Facts) : Bool := r.subjectPresent f && r.appliesWhen.holds f

/-- Applicability implies that the subject's facts are present. -/
theorem applicable_subject_present (r : Rule) (f : Facts) (h : r.applicable f = true) :
    r.subjectPresent f = true := by
  have h' := h
  simp [Rule.applicable] at h'
  exact h'.1

/-- What the subject is actually asked to do, with its source article and the
    exact version and hash it was read from (the audit trail of a decision). -/
structure Obligation where
  ruleId : String
  subject : SubjectKind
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
def decide (rules : List Rule) (f : Facts) : List Obligation :=
  rules.filterMap fun r =>
    if r.applicable f then
      some
        { ruleId := r.id
          subject := r.subject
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

@[simp] theorem decide_nil (f : Facts) : decide [] f = [] := rfl

/-- One applicable rule yields exactly one obligation, with its id. -/
theorem decide_single (r : Rule) (f : Facts) (h : r.applicable f = true) :
    (decide [r] f).map (fun o => o.ruleId) = [r.id] := by
  simp [decide, h]

/-- One inapplicable rule yields nothing. -/
theorem decide_single_not (r : Rule) (f : Facts) (h : r.applicable f = false) :
    decide [r] f = [] := by
  simp [decide, h]

/-- Everything decided comes from some rule that applies. -/
theorem mem_decide {o : Obligation} {rules : List Rule} {f : Facts}
    (h : o ∈ decide rules f) : ∃ r, r ∈ rules ∧ r.applicable f = true ∧ o.ruleId = r.id := by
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
theorem decide_length_le (rules : List Rule) (f : Facts) :
    (decide rules f).length ≤ rules.length := by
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
theorem escalate_iff (rules : List Rule) (f : Facts) {o : Obligation}
    (h : o ∈ decide rules f) : o.escalate = true ↔ o.requirement.isOpenEnded = true := by
  unfold decide at h
  rw [List.mem_filterMap] at h
  obtain ⟨r, _, hsome⟩ := h
  split at hsome
  · simp only [Option.some.injEq] at hsome
    subst hsome
    simp [Requirement.isOpenEnded]
  · simp at hsome

end Company
