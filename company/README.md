# Company proof layer (Switzerland)

A company compliance layer built on top of swiss-law-audit's corpus method.
It answers, with evidence and machine-checked proofs, two questions for a
company or an individual in Switzerland:

  1. which obligations apply to us, given our facts?
  2. where does the answer stop being a computation and need a lawyer?

It is not legal advice. It is a proof layer: a decision engine over hand-encoded
rules, each rule tied to a verbatim article of an official Fedlex text, with an
explicit escalation when the law is open-ended.

## The seven layers and where each lives

  1. Applicability
     company/registry/sources.json   acts in force, pinned version, article list,
                                     sha256 of every DE/FR/IT XML file
     company/acts/*.json             articles modelled, per act
     Company.Core registrySound      every rule lands on a modelled article
  2. Facts
     Company.Core Company, Individual, Facts  typed facts only, no string atoms
     company/profiles/*.json        company and individual profiles,
                                   generated into Lean
  3. Obligations as code
     Company.Core Rule             subject, kind, actor, condition, override
                                   edges, requirement, provenance
     company/acts/*.json            one encoded provision per rule
  4. Decision
     Company.Core decide            applicable rules -> obligations, in order
     Company.Tests                 golden decisions per profile (#guard)
  5. Assurance
     Company.Core theorems         meaning of thresholds, boundary pairs,
                                     weakening, conjunction/disjunction
                                     elimination, engine properties
     Company.Tests                 boundary pairs for every threshold used,
                                     registry/provenance/override checks
  6. Evidence
     Company.Core Provenance       act, article, paragraph, version,
                                     source hash, verbatim quote
     company/registry/evidence     official text of every cited article
     company/registry/sources     XML hashes and multilingual article lists
  7. Judgment
     company/registry/reviews.json review level per act (ai-checked,
                                     third-party, expert)
     requirement .openEnded        the only thing that escalates
     company/tools/check.py        a human review level needs reviewer + date

## What is borrowed, and from where

  From swiss-law-audit: Fedlex as the source of truth, DE/FR/IT versions kept
  together, sha256 pinning, honest classification of what is proved versus
  what is a candidate, and a cross-check against the existing corpus findings.

  From eu-law-lean: one act per module, an article ledger with a mechanical
  citation check, general theorems instead of point instances, no sorry and
  no native_decide, an axiom gate, shared core used by every act, and
  generated coverage files that are never hand-edited.

  From lean-canadian-law: rules as typed data (conditions, overrides, formulas,
  amounts, definition links), a property layer over the full input range,
  the hard separation between kernel-proved and executable checks, independent
  verification, and the discipline that a candidate is never a verdict.

## Commands

  python3 company/tools/fetch_act.py       download the modelled acts (network)
  python3 company/tools/generate_rules.py  acts JSON -> Lean, evidence, tests
  python3 company/tools/check.py           all checks, including the Lean build
  python3 company/tools/check.py --no-lean data checks only
  lake env lean company/examples/startup_qa.lean   founder and owner questions

The whole pipeline costs seconds, not hours: one SPARQL lookup per act, no
LLM call anywhere.

## Adding an act

  1. create company/acts/<sr>.json with sr, module, articles (covered/partly/
     notModelled) and rules; each rule needs id, kind, actor, statement,
     article, quote, appliesWhen and requirement;
  2. run fetch_act.py (fills sources.json and the parsed cache);
  3. run generate_rules.py (fails if a quote is not verbatim, an article is not
     in the official list, or a covered article has no rule);
  4. run check.py and fix what it reports;
  5. add a review entry in reviews.json, honestly (an AI check is ai-checked).

The condition vocabulary is closed: adding a fact means adding a field to
Company and a constructor to Condition in Company/Core.lean, with the rule that
needs it. Nothing in an act JSON can test a fact that the core does not define.

## What is checked

  - every rule cites an article in the official article list;
  - every quote is a verbatim substring of the official German text;
  - evidence version and source hash equal the registry's;
  - every covered article is cited, every rule id is unique;
  - rules carry complete provenance, and registrySound holds (by decide);
  - escalation is exactly an open-ended requirement (general theorem);
  - the decision engine emits at most one obligation per rule;
  - golden decisions match per company profile (#guard at build time);
  - the Lean build passes and only standard axioms are used;
  - a human review level has a named reviewer and date;
  - generated files are not stale;
  - modelled articles missing from FR or IT versions are reported;
  - broken references in the existing swiss-law-audit findings for the
    modelled acts are reported (company/registry/corpus_report.json).

## Current state

  Acts: nDSG (SR 235.1), OR (SR 220), ArG (SR 822.11), GlG (SR 151.1),
        MWSTG (SR 641.20), AHVG (SR 831.10), UVG (SR 832.20), GwG (SR 955.0),
        VwVG (SR 172.021), BGG (SR 173.110), ZPO (SR 272), BV (SR 101),
        KVG (SR 832.10), BVG (SR 831.40) and SchKG (SR 281.1), each pinned to
        one Fedlex version in sources.json
  Rules: 202 over 146 articles: 98 for companies, 53 for individuals and
        51 for the party role shared by both
  Profiles: three company profiles, three individual ones, each with a Facts
            view, plus a party role where procedure facts are set
  Existing engines registered: 5 (DBG, ELG, ZGB, StGB, BV), never re-encoded
  Independent legal review: none yet; all fifteen acts are AI-checked only.
  Measured cost: fetch of fifteen acts 19 s, full Lean build 3 s, all checks 6 s,
  zero LLM calls in the pipeline.

## Readings recorded as assumptions

Each is a legal reading, not a fact proved by the kernel:

  - nDSG Art. 12(5) is modelled as a direct SME exemption. In the statute it
    empowers the Federal Council to provide exceptions; the ordinance (DSV)
    is not modelled.
  - nDSG Art. 24 "high risk" is a company fact (reportableBreach), and
    Art. 22 "high risk" is a company fact (highRiskProcessing). The engine
    does not assess risk.
  - nDSG Art. 19(5) "one month" is deadlineMonths 1; Art. 25(7) "as a rule
    within 30 days" is deadlineDays 30.
  - OR Art. 716a is modelled for corporations only; the GmbH parallel
    (Art. 810 OR) is not modelled.
  - OR Art. 962 "listed and the exchange requires it" is one fact, isListed;
    the exchange's own requirement is not modelled.
  - "juristische Personen" (OR 957) is the legalPerson condition:
    corporation, limited liability company, association, foundation.
  - "vollendetes 20. Altersjahr" (OR 329a) is age ≥ 20, modelled as two
    exclusive rules (five weeks below, four weeks from 20), so the boundary
    is proved on both sides.
  - OR Art. 324a's three weeks in the first service year are the statutory
    default; longer periods by agreement, NAV or CBA are not modelled.
  - The nDSG individual rules are powers (rights) of the data subject, not
    duties: they tell a person what they can ask for, not what they must do.
  - A rule only applies to its own subject (Rule.subjectPresent): a company
    rule whose condition is a negation cannot fire on an individual, and
    conversely.
  - nDSG cross-border disclosure (Art. 16, 17) is modelled as an action to
    check adequacy or a guarantee, not as a computed adequacy status; the
    EDÖB consultation (Art. 23) triggers on the high-risk fact.
  - nDSG portability (Art. 28) folds its two statutory conditions into the
    dataProcessed and portabilityRequest facts; the Art. 32 remedies are
    powers of the data subject.
  - ArG Art. 9's 45/50 hour split is the officeOrTechnicalStaff fact; the
    industrial-establishment criterion is folded into that fact. The 25
    percent overtime supplement (Art. 13) is a power of the employee, and the
    60-hour threshold for office staff is stated in the action, not tested.
  - ArG family duties (Art. 36) is one fact. The statutory definition
    (children under 15, dependent relatives) is not modelled, and the
    employer's duties are stated as the employee's powers.
  - GlG Art. 13a to 13i (pay equity analysis) is modelled for private
    employers with 100+ employees. The Art. 13b exemption grounds are one
    fact (payEquityExempt), and the analysis method itself is not modelled.
  - GlG discrimination is a victim fact (discriminationVictim,
    harassmentVictim), not an adjudicated finding; the burden-of-proof rule
    (Art. 6) is a power of the employee, not an automatic finding.
  - MWSTG registration is modelled from Art. 10(2)(a) a contrario: at CHF
    100,000 turnover the liability starts (the text exempts "less than").
    That is why smallShop was lowered to CHF 90,000. The 2.6 percent reduced
    rate and the 3.8 percent accommodation rate are stated as a calculation,
    not applied to a specific supply.
  - The versions are pinned in sources.json (see the Current state list) and
    rerunning fetch_act.py can advance them, and then everything is
    regenerated and re-checked.

## Limits

  - Only four acts are modelled. The remaining company-relevant acts (GwG,
    MWSTG, UVG, AHVG, BEHG, ...) are not covered, and individual guidance
    covers only employment, tenancy basics, equality and data-subject rights,
    not social insurance, tax or family law.
  - The extraction from XML to facts is code, not proof; the registry records
    the exact source hashes so a reader can refetch and compare.
  - Rules are hand-encoded, and a quote match proves the words exist, not that
    the encoding is the correct legal reading. Legal review is the missing
    layer, and reviews.json says so.
  - Conditions are a fixed vocabulary. Facts outside it (intent, reasonableness,
    case law) are not modelled; open-ended duties escalate instead.
  - No cantonal law, no case law, no procedural deadlines beyond the modelled
    articles.
