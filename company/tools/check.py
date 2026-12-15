#!/usr/bin/env python3
"""Check the company layer end to end, offline first.

Hard checks (exit 1 on failure):
  1. every act in company/acts has a fetched source and a generated module;
  2. every rule cites an article that exists in the act's official article list,
     is marked covered or partly, and has evidence text;
  3. every quote is a verbatim substring of the evidence text;
  4. the evidence source hash and version equal the registry's;
  5. rule ids are unique across acts;
  6. every covered article is cited by at least one rule;
  7. reviews.json is valid: known levels, and a human level needs a reviewer
     and a date (an AI check is never recorded as third-party);
  8. the generated Lean and evidence files match a fresh generation (no drift);
  9. the Lean build passes and the axiom check reports only standard axioms
     (skipped with --no-lean).

Soft reports (never fail): multilingual article-list divergences, and broken
references in the existing project audit (data/findings_verified.json) for the
modelled acts. They are written to company/registry/corpus_report.json.
"""
from __future__ import annotations

import hashlib
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
COMPANY = ROOT / "company"
ACTS_DIR = COMPANY / "acts"
PROFILES_DIR = COMPANY / "profiles"
LEAN_DIR = COMPANY / "lean"
REGISTRY_DIR = COMPANY / "registry"
EVIDENCE_DIR = REGISTRY_DIR / "evidence"
SOURCES_PATH = REGISTRY_DIR / "sources.json"
REVIEWS_PATH = REGISTRY_DIR / "reviews.json"
ENGINES_PATH = REGISTRY_DIR / "engines.json"
FINDINGS_PATH = ROOT / "data" / "findings_verified.json"
REPORT_PATH = REGISTRY_DIR / "corpus_report.json"
LEVELS = ("ai-checked", "third-party", "expert")


class Fail(Exception):
    pass


def norm(s: str) -> str:
    return re.sub(r"\s+", " ", s).strip()


def sha(p: Path) -> str:
    return hashlib.sha256(p.read_bytes()).hexdigest()


def load(p: Path):
    return json.loads(p.read_text(encoding="utf-8"))


def generated_files() -> list[Path]:
    files = sorted((LEAN_DIR / "Company" / "Acts").glob("*.lean"))
    files += [LEAN_DIR / "Company" / "Rules.lean", LEAN_DIR / "Company" / "Profiles.lean",
              LEAN_DIR / "Company" / "Tests.lean"]
    files += sorted(EVIDENCE_DIR.glob("*.json"))
    return files


def check_acts(acts: list[dict], sources: dict) -> list[str]:
    errors = []
    for act in acts:
        sr = act["sr"]
        if sr not in sources:
            errors.append("%s: no fetched source (run fetch_act.py)" % sr)
            continue
        src = sources[sr]
        ev_path = EVIDENCE_DIR / (sr + ".json")
        if not ev_path.exists():
            errors.append("%s: no evidence file (run generate_rules.py)" % sr)
            continue
        ev = load(ev_path)
        de = src["languages"]["de"]
        if ev["sourceSha"] != de["sha256"] or ev["version"] != de["version"]:
            errors.append("%s: evidence was built from another version or hash" % sr)
        ids = set()
        cited = set()
        for r in act.get("rules", []):
            rid, art = r["id"], r["article"]
            if rid in ids:
                errors.append("duplicate rule id %s" % rid)
            ids.add(rid)
            if art not in src["articleList"]:
                errors.append("%s: Art. %s not in the official article list" % (rid, art))
            if act.get("articles", {}).get(art) not in ("covered", "partly"):
                errors.append("%s: Art. %s is not marked covered or partly" % (rid, art))
            entry = ev["articles"].get(art)
            if entry is None:
                errors.append("%s: Art. %s has no evidence text" % (rid, art))
                continue
            if norm(r["quote"]) not in norm(entry["text"]):
                errors.append("%s: quote is not verbatim in Art. %s" % (rid, art))
            if r["id"] not in entry["rules"]:
                errors.append("%s: Art. %s evidence does not list the rule" % (rid, art))
            cited.add(art)
        for art, status in act.get("articles", {}).items():
            if status != "notModelled" and art not in cited:
                errors.append("%s: Art. %s marked %s but no rule cites it" % (sr, art, status))
    return errors


def check_multilingual(acts: list[dict], sources: dict) -> list[str]:
    warnings = []
    for act in acts:
        sr = act["sr"]
        src = sources.get(sr, {})
        cited = {r["article"] for r in act.get("rules", [])}
        for lang, div in src.get("divergences", {}).items():
            missing = sorted(set(div.get("missing", [])) & cited)
            if missing:
                warnings.append("%s: modelled articles %s are absent from the %s version" % (sr, missing, lang))
    return warnings


def check_reviews(acts: list[dict]) -> tuple[list[str], str]:
    if not REVIEWS_PATH.exists():
        return ["reviews.json is missing"], ""
    reviews = load(REVIEWS_PATH)
    errors = []
    human = 0
    for act in acts:
        sr = act["sr"]
        r = reviews.get(sr)
        if not r:
            errors.append("%s: no review entry" % sr)
            continue
        if r.get("level") not in LEVELS:
            errors.append("%s: unknown review level %r" % (sr, r.get("level")))
        if r.get("level") in ("third-party", "expert"):
            human += 1
            if not r.get("reviewer") or not r.get("date"):
                errors.append("%s: a human review level needs reviewer and date" % sr)
    return errors, "%d of %d acts independently reviewed (third-party or expert)" % (human, len(acts))


def check_engines() -> tuple[list[str], str]:
    """Existing executable engines are registered, never re-encoded."""
    if not ENGINES_PATH.exists():
        return [], "no engine registry"
    engines = load(ENGINES_PATH)
    errors = []
    for e in engines:
        for k in ("sr", "shortTitle", "module", "path", "scope", "limit"):
            if not e.get(k):
                errors.append("engine %s: missing %s" % (e.get("module", "?"), k))
        if e.get("path") and not (ROOT / e["path"]).exists():
            errors.append("engine %s: %s does not exist" % (e.get("module", "?"), e["path"]))
    return errors, "%d existing engines registered" % len(engines)


def check_drift() -> list[str]:
    before = {p: sha(p) for p in generated_files() if p.exists()}
    gen = COMPANY / "tools" / "generate_rules.py"
    res = subprocess.run([sys.executable, str(gen)], capture_output=True, text=True)
    if res.returncode != 0:
        return ["generator fails: " + (res.stdout + res.stderr).strip()[-400:]]
    after = {p: sha(p) for p in generated_files() if p.exists()}
    drift = [str(p.relative_to(ROOT)) for p in set(before) | set(after) if before.get(p) != after.get(p)]
    return ["generated file is stale: %s (rerun generate_rules.py)" % d for d in sorted(drift)]


def check_lean() -> list[str]:
    errors = []
    res = subprocess.run(["lake", "build", "Company"], cwd=str(ROOT), capture_output=True, text=True)
    if res.returncode != 0:
        errors.append("lake build Company failed:\n" + (res.stdout + res.stderr)[-1200:])
    errors += check_axioms()
    return errors


DECL_RE = re.compile(r"^(?:theorem|lemma|def)\s+([A-Za-z_][A-Za-z0-9_'.]*)", re.M)
ALLOWED_AXIOMS = {"propext", "Classical.choice", "Quot.sound"}


def check_axioms() -> list[str]:
    """Every named theorem and def must use only the standard axioms.

    Written as a generated `#print axioms` file rather than an environment walk:
    the Lean 4.37 environment API does not expose the imported constants as a list.
    """
    names = set()
    for p in sorted(LEAN_DIR.rglob("*.lean")):
        for m in DECL_RE.finditer(p.read_text(encoding="utf-8")):
            names.add("Company." + m.group(1))
    cache = COMPANY / ".cache"
    cache.mkdir(parents=True, exist_ok=True)
    probe = cache / "axioms_check.lean"
    probe.write_text(
        "import Company.Rules\nimport Company.Profiles\n\n"
        + "\n".join("#print axioms " + n for n in sorted(names)) + "\n",
        encoding="utf-8",
    )
    res = subprocess.run(
        ["lake", "env", "lean", str(probe)], cwd=str(ROOT), capture_output=True, text=True
    )
    out = res.stdout + res.stderr
    errors = []
    for line in out.splitlines():
        if "depends on axioms" in line:
            m = re.search(r"\[(.*)\]", line)
            axs = [x.strip() for x in m.group(1).split(",")] if m else []
            extra = [a for a in axs if a not in ALLOWED_AXIOMS]
            if extra:
                errors.append("axiom check: " + line.strip())
        elif "error" in line.lower():
            errors.append("axiom check: " + line.strip())
    if res.returncode != 0 and not errors:
        errors.append("axiom check failed:\n" + out[-800:])
    return errors


def corpus_report(acts: list[dict]) -> dict:
    if not FINDINGS_PATH.exists():
        return {"note": "data/findings_verified.json not present; run the main audit pipeline to cross-check"}
    findings = load(FINDINGS_PATH)
    srs = {a["sr"] for a in acts}
    by_act: dict[str, dict] = {}
    for f in findings:
        if f.get("source_sr") in srs or f.get("target_sr") in srs:
            key = f.get("source_sr") if f.get("source_sr") in srs else f.get("target_sr")
            slot = by_act.setdefault(key, {"count": 0, "byType": {}, "ids": []})
            slot["count"] += 1
            slot["byType"][f["error_type"]] = slot["byType"].get(f["error_type"], 0) + 1
            if len(slot["ids"]) < 20:
                slot["ids"].append(f["id"])
    return {
        "note": "Broken references in the existing swiss-law-audit findings for the modelled acts. A warning, not a company duty: the act's own cross-references are unreliable at these points, so a rule resting on them needs care.",
        "acts": by_act,
    }


def main() -> int:
    args = set(sys.argv[1:])
    acts = [load(p) for p in sorted(ACTS_DIR.glob("*.json"))]
    sources = load(SOURCES_PATH)["acts"] if SOURCES_PATH.exists() else {}
    errors: list[str] = []
    if not acts:
        errors.append("no acts")
    errors += check_acts(acts, sources)
    warnings = check_multilingual(acts, sources)
    rev_errors, rev_line = check_reviews(acts)
    errors += rev_errors
    eng_errors, eng_line = check_engines()
    errors += eng_errors
    errors += check_drift()
    if "--no-lean" not in args:
        errors += check_lean()
    report = corpus_report(acts)
    REPORT_PATH.parent.mkdir(parents=True, exist_ok=True)
    REPORT_PATH.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    print("acts: %d, rules: %d, articles cited: %d" % (
        len(acts), sum(len(a.get("rules", [])) for a in acts),
        len({(a["sr"], r["article"]) for a in acts for r in a.get("rules", [])})))
    print("review: " + rev_line)
    print("engines: " + eng_line)
    for w in warnings:
        print("WARN " + w)
    for sr, slot in report.get("acts", {}).items():
        print("corpus SR %s: %d findings %s" % (sr, slot["count"], slot["byType"]))
    if errors:
        print("\nFAIL")
        for e in errors:
            print(" - " + e)
        return 1
    print("\nOK: acts, evidence, quotes, registry, reviews, generated files and Lean checks agree")
    return 0


if __name__ == "__main__":
    sys.exit(main())
