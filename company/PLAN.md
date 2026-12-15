# Plan: processing Swiss law into Lean with the guidance method

Goal: extend company/ from two acts to a prioritised, reviewed corpus of
Swiss law, for companies and individuals, at the least compute and LLM cost.

Architecture: one generic Lean core (Company.Core), one JSON file per act
(company/acts/<sr>.json), one deterministic generator, one checker. Nothing
per-act is hand-written in Lean. The only model cost is reading an act and
writing its rule JSON; everything else is seconds of local compute.

Stack: Lean 4 (no Mathlib), Python 3 stdlib, Fedlex SPARQL and Akoma Ntoso XML,
CELLAR article digests for EU comparison only.

---

## 1. What exists (measured 2026-12-14)

  acts            2 (nDSG 235.1, OR 220)
  rules           39 over 22 articles (25 company, 14 individual)
  profiles        4 (2 company, 2 individual)
  fetch           5.6 s for both acts
  Lean build      3 s for the whole repository
  all checks      3.6 s
  LLM calls       0 in the pipeline

Adding an act means: fetch (seconds), read the digest (one tool result), write
the rule JSON (the only model work), generate, build, check (seconds).

## 2. Prioritisation rubric

Each act is scored 1 to 5 on five criteria. Score = R x H x S x U / E.

  R  Reach: how many companies or individuals the act actually binds.
  H  Harm: the cost of a wrong answer (money, liberty, health, closure).
  S  Shape: how far the act is rule-shaped (thresholds, deadlines, amounts,
     definitions) rather than standard-shaped ("good faith", "proportional").
  U  Reuse: existing swiss-law-audit data, findings, or a formal engine.
  E  Effort: inverse. 1 = an act with tens of operative articles, 5 = an act
     with hundreds and heavy cross-references.

Scores below are initial estimates. They are revised after the first digest of
an act, and the revision is recorded in the act JSON as "priorityNote".

## 3. Act shortlist and tiers

Tier 1, do first (score >= 100):

  SR 235.1  nDSG        R5 H4 S4 U5 E1  400   DONE core, extend rights
  SR 831.30 ELG         R3 H5 S4 U5 E2  150   existing ElgFormal engine
  SR 642.11 DBG         R5 H4 S4 U5 E3  133   existing DbgFormal engine
  SR 220    OR          R5 H5 S3 U5 E2  188   DONE core, extend employment
  SR 210    ZGB         R3 H4 S4 U5 E3   80   existing ZgbInheritance

Tier 2, the company and worker core (50 to 99):

  SR 822.11 ArG         R5 H4 S4 U2 E2   80   working time, health
  SR 641.20 MWSTG       R5 H5 S4 U2 E3   67   VAT
  SR 151.1  GlG         R4 H4 S4 U2 E2   64   equality at work
  SR 281.1  SchKG       R5 H5 S3 U3 E4   56   debt enforcement
  SR 955.0  GwG         R4 H5 S4 U2 E3   53   anti-money laundering
  SR 831.10 AHVG        R5 H5 S3 U2 E3   50   contributions, pensions
  SR 832.20 UVG         R5 H5 S3 U2 E3   50   accident insurance
  SR 311.0  StGB        R2 H5 S4 U5 E3   67   existing StgbSentencing
  SR 151.3  BehiG       R3 H4 S4 U2 E2   48

Tier 3, important but narrower (30 to 49):

  SR 832.10 KVG         R5 H4 S3 U2 E3   40   health insurance
  SR 831.40 BVG         R5 H4 S3 U2 E3   40   occupational pensions
  SR 954.1  FINIG       R3 H5 S4 U2 E3   40   financial institutions
  SR 952.0  BankG       R3 H5 S4 U2 E3   40
  SR 172.021 VwVG       R4 H4 S4 U2 E3   43   procedure
  SR 641.71 BEHG        R4 H4 S3 U2 E2   48   CO2 levy
  SR 101    BV          R5 H5 S2 U2 E3   33   constitutional frame
  SR 221.229.1 VVG      R4 H4 S3 U2 E3   32   insurance contract
  SR 173.110 BGG       R3 H4 S4 U2 E3   32   appeals
  SR 272    ZPO         R5 H4 S3 U2 E4   30   civil procedure

Tier 4, later or never (score < 30 or low reach):

  SR 956.1 KAG, specialised financial acts, sector ordinances, and every
  cantonal act. Cantonal law is phase 5: it matters for permits and taxes,
  but it multiplies the source count by 26 and is not started before the
  federal core is reviewed.

## 4. Batches

### Batch 0: framework (done)

- [x] Company.Core with Facts (company and individual), Condition, Rule,
      Obligation, decide, registry, properties.
- [x] fetch_act.py, generate_rules.py, check.py.
- [x] nDSG and OR core rules, 4 profiles, evidence, reviews, CI.

### Batch 1: finish the two seed acts (in progress)

- [x] nDSG: Art. 13 (certification), 16 (cross-border), 17 (exceptions),
      23 (EDÖB consultation and the advisor exemption), 28 (portability),
      32 (rectification, personality action, note of dispute).
      Arts. 33 and 35 are excluded: 33 binds federal organs, 35 is a pilot
      scheme of the Federal Council, neither addresses a company or person.
- [ ] nDSG: Art. 6(6)-(7) consent, 9, 11, 14, 18, 30, 34 (federal organs).
- [x] OR: employment (328, 329d, 330b, 336d, 337), tenancy (266a, 269),
      company law (725, 727, 958e).
- [ ] OR: further employment (329d done, add 331, 336c), tenancy
      (253, 256, 266b-l), company law (620, 697, 698, 716b, 717).
- [x] Override edges between real rules: DSG-12-5 over DSG-12-1,
      DSG-17-1 over DSG-16-1, DSG-23-4 over DSG-23-1.
- [ ] Independent review of one act, recorded in reviews.json.

### Batch 2: register existing engines before writing new ones

- [x] Register DBG, ELG, ZGB inheritance, StGB sentencing and the BV
      reasoning engine in company/registry/engines.json, with scope and limit.
- [ ] Show the registered engines in the registry report and in a web page.
- [ ] Encode only the procedural and definitional obligations the engines do
      not cover, and link them to the engine's findings.

### Batch 3: company and worker core (Tier 2)

One act per round, in score order except where a pair is better modelled
together (AHVG with UVG, GlG with BehiG).

- [x] ArG 822.11: weekly maximum (45/50), 14-hour day, overtime caps and
      supplement, breaks, night work permit and consent, continuous operation,
      family-duties powers (Arts. 9, 10, 12, 13, 15, 16, 17, 24, 36).
- [x] MWSTG 641.20: registration threshold and exemption, rates, invoice content,
      showing tax without registration, input tax, quarterly settlement, net tax
      rate method, acquisition tax, import deferral, annual correction
      (Arts. 10, 25, 26, 27, 28, 35, 37, 45, 63, 72).
- [x] AHVG 831.10: employer contribution duty, 4.35 percent, deduction and remittance,
      employee's right to have contributions paid, damage liability and the
      subsidiary liability of the board (Arts. 12, 13, 14, 52).
- [x] UVG 832.20: insurance start and end, insured earnings, employer and employee
      premium shares, deduction limits, 14-day reporting, extension and
      replacement-cost powers (Arts. 3, 12, 15, 91, 92).
- [x] GwG 955.0: identification, beneficial owner, nature and purpose, unusual
      transactions, records and retention, organisation and training, MROS
      reporting, five-day freeze and the good-faith saving (Arts. 3, 4, 6, 7,
      8, 9, 10, 11), with a financial intermediary profile.
- [x] GlG 151.1: discrimination and harassment ban, remedies, burden of proof,
      pay equity analysis for 100+ employees with its exemptions and review,
      employee information and listed-company publication (Arts. 3, 4, 5, 6,
      8, 10, 13a, 13b, 13d, 13g, 13h).
- [x] SchKG 281.1: objection within ten days, partial objection, continuation
      after 20 days and its one-year expiry, unseizable items, income seizure and
      its one-year limit, the new-assets objection and its 20-day court claim,
      and arrest for creditors (Arts. 74, 88, 92, 93, 265a, 271).
- [x] KVG 832.10: compulsory insurance and its three-month deadline, free choice
      of insurer, benefits for illness, premiums, cost sharing (franchise plus
      10 percent) and cantonal premium reduction (Arts. 3, 4, 25, 61, 64, 65).
- [x] BVG 831.40: compulsory affiliation and the wage threshold, coordinated
      salary, age credits, early and deferred retirement, retirement assets and
      minimum interest, pension versus quarter lump sum (Arts. 2, 7, 8, 13, 15,
      16, 37).

### Batch 4: procedure and constitutional frame

Design finding (2026-12-14, from the VwVG attempt): procedure rights attach to
the party, a role that both a company and an individual can hold, not to the
company or individual facts. Encoding VwVG by duplicating receivedRuling,
deadlineMissed, restorationRequested and filesRequested on both structures
would be the wrong model. Resolved:
- [x] `Facts.party : Option Party` (hasRepresentative, rulingReceived,
      deadlineMissed, restorationRequested, filesRequested) with `inParty`, and
      SubjectKind.party, so a party rule is checked against party facts.
- [x] VwVG 172.021 encoded (Arts. 11, 24, 26, 29, 30, 32, 50, 52, 55, 64),
      exercised by the company and the employee profiles.
- [x] BGG 173.110: legal writing content, standstill periods, no extension,
      restoration, oral hearing, public hearing, cash-expense advance, free
      legal aid, cost allocation and party compensation (Arts. 42, 46, 47, 50,
      57, 59, 63, 64, 66, 68).
- [x] ZPO 272: right to be heard with file access and response time, lis
      pendens, refiling after withdrawal, cost concepts, conciliation, claim
      authorisation period, tenancy 30-day period, appeal deadline, new facts
      and appeal court powers (Arts. 53, 62, 63, 95, 197, 209, 311, 317, 318).
- [x] BV 101: dignity, equality including equal pay, good faith, property,
      economic freedom, procedural guarantees, free legal aid, independent
      court, restriction test, federal supremacy, tax principles and tax cap,
      binding federal law, access to the Federal Court (Arts. 7, 8, 9, 26, 27,
      29, 30, 36, 49, 127, 128, 190, 191). Most guarantees escalate as
      open-ended.

### Batch 5: cantonal (not started here)

- [ ] Choose three cantons with different legal styles (VD, ZH, TI).
- [ ] Reuse the same method with a canton field in the registry.
- [ ] Only acts that differ from federal law are encoded.

## 5. Per-act workflow (bite-sized, exact commands)

For act SR <sr>:

1. Create or extend company/acts/<sr>.json:
       {"sr": "<sr>", "module": "<Area>", "shortTitle": "...",
        "articles": {}, "rules": []}
2. Fetch (network, seconds):
       python3 company/tools/fetch_act.py
   It writes company/registry/sources.json and the parsed cache.
3. Read the digest, never the whole act:
       python3 - <<'PY'
       import json
       d = json.load(open("company/.cache/parsed/<sr>.de.json"))
       for a in ["<art1>", "<art2>"]:
           x = d["articles"][a]
           print(a, x["heading"])
           for k, v in x["paragraphs"].items():
               print(" ", k, " ".join(v.split())[:400])
       PY
4. For each encoded article, add one rule with id, subject, kind, actor,
   statement, article, paragraph, quote (a verbatim sentence from the digest),
   appliesWhen (the closed vocabulary) and requirement. If the reading needs
   an assumption, write it in the act JSON "assumptions" list and in
   company/README.md.
5. Mark the article in "articles" as covered or partly.
6. Generate (fails on a bad quote, an unlisted article, or an uncited
   covered article):
       python3 company/tools/generate_rules.py
7. Build and check:
       lake build Company
       python3 company/tools/check.py
8. Record the review honestly in company/registry/reviews.json. An AI check
   is "ai-checked", never "third-party".
9. Commit only the act JSON, generated files and evidence:
       git add company/acts/<sr>.json company/lean company/registry
       git commit -m "feat(company): model <short title> (<sr>)"

Token discipline: one digest read per batch, 5 to 10 rules per write, no
re-reading of the act, no hand-written Lean, one check per batch.

## 6. Definition of done

Per rule:
  - article exists in the official list, quote is verbatim, provenance complete;
  - condition uses only its subject's vocabulary;
  - an open-ended reading escalates instead of guessing;
  - the golden decision for at least one profile exercises it.

Per act:
  - every covered article cited, every rule checked;
  - lake build and check.py pass;
  - a review entry exists, with its level and scope;
  - the assumptions are written down.

## 7. Verification and maintenance

  python3 company/tools/check.py       every batch, local
  lake build                           every batch, CI
  python3 company/tools/fetch_act.py   quarterly, to detect version drift
  git diff company/registry/sources.json after a quarterly fetch shows
  whether an act changed; if it did, regenerate, re-check, and re-review the
  changed articles.

The existing swiss-law-audit findings are read on every check for the modelled
acts (company/registry/corpus_report.json): a broken reference in an act that a
rule relies on is surfaced, not silently trusted.

## 8. Cost model

Measured, deterministic:
  fetch            ~3 s per act
  generate/build   ~3 s for the whole layer
  check            ~4 s

Model cost, the only real cost:
  reading a digest          ~1k to 3k tokens per act
  writing one rule          ~500 to 1.5k tokens
  a 15-rule act             ~10k to 25k tokens, plus review
  independent legal review  human time, not tokens, and the true bottleneck

To spend less: encode only the articles a profile can reach, reuse a sibling
rule as a template, batch writes, and never ask a model to re-derive what the
generator or the kernel already checks.

## 9. Coverage matrix

  Surface                 Now                        Plan
  company facts           15 fields                  add per act, never speculatively
  individual facts        7 fields                   add per act
  acts                    2                          12 federal by Batch 4
  articles modelled       22                         ~150
  rules                   39                         ~250
  profiles                4                          12 (one per act family)
  override edges          2                          one per interacting rule pair
  independent reviews     0                          one per high-harm act
  cantons                 0                          phase 5, three cantons

Explicit exclusions: case law, ordinances not cited by a modelled act, EU law
(covered by eu-law-lean), cantonal law before phase 5, and any automatic
assessment of "risk", "proportionality" or "good faith" (those escalate).

## 10. Risks and mitigations

  Wrong legal reading:      quote check plus a review level per act; open-ended
                            text escalates; no act is called reviewed by an AI.
  Version drift:            sources.json pins the version and hash; quarterly
                            refetch plus a diff.
  Extraction boundary:      official XML to facts is code, not proof; the
                            registry records hashes and an independent verifier
                            recounts the article lists from the XML.
  Token blow-up:            digest only, one act at a time, generated Lean,
                            no re-reading.
  False completeness:       COVERAGE-style ledger per act; an act is "partly"
                            until every operative article is decided.
  Over-trust by users:      every output carries article, version and hash;
                            open-ended rules say "escalate"; the README says
                            this is not legal advice.

## 11. Next three actions

1. Encode MWSTG 641.20 (registration threshold, tax period, invoicing,
   input tax deduction).
2. Send one modelled act to an independent legal reviewer and record the
   verdict in reviews.json.
3. Encode SchKG 281.1 (seizure limits, wage garnishment, hardship) or KVG/BVG,
   whichever the next digest shows to be cheaper.
