import Company.Rules
import Company.Profiles
open Company

def compact (os : List Obligation) : List (String × String × Bool) :=
  os.map (fun o => (o.ruleId, o.article, o.escalate))

-- Q1: a 120-employee services company, already set up (the example profile).
#eval "Q1 business owner"
#eval (compact (decide allRules exampleCompanyFacts)).length
#eval (compact (decide allRules exampleCompanyFacts)).take 40

-- Q2: a startup founder: 3-person SaaS GmbH, customer personal data,
-- automated decisions and high-risk processing, no turnover yet, founder employed.
def startupCompany : Company :=
  { legalForm := .limitedLiability, sector := .services, employees := 3,
    annualTurnoverChf := 0, processesPersonalData := true, usesProcessor := true,
    usesAutomatedDecisions := true, highRiskProcessing := true, officeOrTechnicalStaff := true,
    issuesInvoices := true, hasBvgLiableEmployees := true }

def startupFounder : Individual :=
  { age := 28, employed := true, dataProcessed := true, automatedDecision := true,
    requestedAccess := false, swissResident := true, hasHealthInsurance := true,
    needsMedicalTreatment := false, modestMeans := false }

def startupParty : Party :=
  { hasRepresentative := false, rulingReceived := false, debtor := false,
    creditor := false, wageEarner := true }

def startupFacts : Facts :=
  { company := some startupCompany, individual := some startupFounder, party := some startupParty }

#eval "Q2 startup founder"
#eval (compact (decide allRules startupFacts)).length
#eval (compact (decide allRules startupFacts)).take 60

-- Q3: the founder received a payment summons and is the debtor in enforcement.
def founderInEnforcement : Facts :=
  { startupFacts with party := some { startupParty with debtor := true } }

#eval "Q3 payment summons"
#eval (decide allRules founderInEnforcement).filter (fun o => o.sr == "281.1" || o.sr == "272" || o.sr == "172.021") |>.map (fun o => (o.ruleId, o.requirement))

-- Q4: what escalates for the founder, i.e. what the machine refuses to decide.
#eval "Q4 escalations"
#eval (decide allRules startupFacts).filter (fun o => o.escalate) |>.map (fun o => (o.ruleId, o.requirement))

-- Q5: the same founder before the first hire.
def preHireCompany : Company := { startupCompany with employees := 0, hasBvgLiableEmployees := false }
def preHireFacts : Facts := { startupFacts with company := some preHireCompany }

#eval "Q5 pre-hire founder"
#eval (compact (decide allRules preHireFacts)).length
#eval (compact (decide allRules preHireFacts)).take 40
