#!/usr/bin/env python3
"""Fetch the Fedlex Akoma Ntoso XML of the acts this company layer models.

Least-compute design:
  - only the acts named in company/acts/*.json are queried (one SPARQL call
    for their works, one for their XML manifestations), never the whole corpus;
  - the current version (latest dateApplicability <= today) is downloaded
    once per language (de, fr, it) and cached under company/.cache/;
  - company/registry/sources.json keeps the version, the sha256 of every
    XML file and the article list, so later checks need no network.

Stdlib only. Existing project scripts (scripts/01..03) harvest the whole
corpus and write to data/; this tool deliberately shares no state with them.
"""
from __future__ import annotations

import datetime as dt
import hashlib
import json
import re
import sys
import time
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
COMPANY = ROOT / "company"
ACTS_DIR = COMPANY / "acts"
CACHE_DIR = COMPANY / ".cache"
REGISTRY_DIR = COMPANY / "registry"
SOURCES_PATH = REGISTRY_DIR / "sources.json"

SPARQL_ENDPOINT = "https://fedlex.data.admin.ch/sparqlendpoint"
UA = "swiss-law-audit-company/1.0 (formal verification research)"
TODAY = dt.date.today().isoformat()

AKN_NS = "http://docs.oasis-open.org/legaldocml/ns/akn/3.0"
AKN = "{%s}" % AKN_NS
LANG_CODE = {"DEU": "de", "FRA": "fr", "ITA": "it"}
LANG_URI = "http://publications.europa.eu/resource/authority/language/"

PREFIX = """
PREFIX jolux: <http://data.legilux.public.lu/resource/ontology/jolux#>
PREFIX skos: <http://www.w3.org/2004/02/skos/core#>
PREFIX xsd: <http://www.w3.org/2001/XMLSchema#>
"""


def sparql(query: str) -> list[dict]:
    data = urllib.parse.urlencode({"query": PREFIX + query}).encode()
    req = urllib.request.Request(
        SPARQL_ENDPOINT,
        data=data,
        headers={"Accept": "application/sparql-results+json", "User-Agent": UA},
    )
    last = None
    for attempt in range(4):
        try:
            with urllib.request.urlopen(req, timeout=180) as r:
                return json.load(r)["results"]["bindings"]
        except Exception as e:  # network jitter only; never raised silently
            last = e
            time.sleep(2 ** attempt)
    raise RuntimeError("SPARQL failed after retries: %s" % last)


def http_get(url: str) -> bytes:
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    last = None
    for attempt in range(4):
        try:
            with urllib.request.urlopen(req, timeout=120) as r:
                return r.read()
        except Exception as e:
            last = e
            time.sleep(2 ** attempt)
    raise RuntimeError("download failed: %s (%s)" % (url, last))


def load_acts() -> list[dict]:
    acts = []
    for p in sorted(ACTS_DIR.glob("*.json")):
        d = json.loads(p.read_text(encoding="utf-8"))
        d["_path"] = str(p)
        acts.append(d)
    return acts


def resolve_work(sr: str) -> str:
    rows = sparql(
        """
SELECT DISTINCT ?work ?end ?start WHERE {
  ?work a jolux:ConsolidationAbstract .
  ?work jolux:classifiedByTaxonomyEntry ?tax .
  ?tax skos:notation ?sr .
  FILTER(STR(?sr) = "%s")
  OPTIONAL { ?work jolux:dateNoLongerInForce ?end . }
  OPTIONAL { ?work jolux:dateEntryInForce ?start . }
} ORDER BY ?work
"""
        % sr
    )
    live = []
    for b in rows:
        end = b.get("end", {}).get("value", "")
        if not end or end > TODAY:
            live.append((b.get("start", {}).get("value", ""), b["work"]["value"]))
    if not live:
        raise RuntimeError("no work in force for SR %s" % sr)
    live.sort()
    return live[-1][1]


def xml_manifestations(works: dict[str, str]) -> dict[str, dict[str, tuple[str, str]]]:
    values = " ".join("<%s>" % w for w in works.values())
    rows = sparql(
        """
SELECT ?work ?dateApp ?lang ?xmlUrl WHERE {
  VALUES ?work { %s }
  ?cons jolux:isMemberOf ?work ;
        jolux:dateApplicability ?dateApp ;
        jolux:isRealizedBy ?expr .
  ?expr jolux:language ?lang ;
        jolux:isEmbodiedBy ?manif .
  VALUES ?lang {
    <http://publications.europa.eu/resource/authority/language/DEU>
    <http://publications.europa.eu/resource/authority/language/FRA>
    <http://publications.europa.eu/resource/authority/language/ITA>
  }
  ?manif jolux:format <http://publications.europa.eu/resource/authority/file-type/XML> ;
         jolux:isExemplifiedBy ?xmlUrl .
}
"""
        % values
    )
    by_work: dict[str, dict[str, list[tuple[str, str]]]] = {}
    for b in rows:
        work = b["work"]["value"]
        lang = LANG_CODE.get(b["lang"]["value"].rsplit("/", 1)[-1])
        if not lang:
            continue
        by_work.setdefault(work, {}).setdefault(lang, []).append(
            (b["dateApp"]["value"], b["xmlUrl"]["value"])
        )
    out: dict[str, dict[str, tuple[str, str]]] = {}
    for work, langs in by_work.items():
        out[work] = {}
        for lang, items in langs.items():
            current = [it for it in sorted(set(items)) if it[0] <= TODAY]
            if current:
                out[work][lang] = current[-1]
    return out


def text_without_notes(el) -> str:
    parts: list[str] = []

    def walk(node):
        tag = node.tag.split("}")[-1] if isinstance(node.tag, str) else ""
        if tag == "authorialNote":
            if node.tail:
                parts.append(node.tail)
            return
        if node.text:
            parts.append(node.text)
        for ch in node:
            walk(ch)
        if tag in ("p", "item", "paragraph", "blockList", "tr", "br", "heading"):
            parts.append("\n")
        if node.tail:
            parts.append(node.tail)

    walk(el)
    raw = "".join(parts)
    lines = [re.sub(r"[ \t\xa0]+", " ", ln).strip() for ln in raw.split("\n")]
    return "\n".join(ln for ln in lines if ln)


def norm_article_num(s: str) -> str:
    s = (s or "").strip()
    s = re.sub(r"^(Art\.?|Artikel|Article)\s*", "", s, flags=re.I)
    s = re.sub(r"\s+", "", s)
    return s


def parse_akn(raw: bytes, lang: str) -> dict:
    root = ET.fromstring(raw)
    title = ""
    for path in (".//%sdocTitle" % AKN, ".//%slongTitle" % AKN, ".//%sshortTitle" % AKN):
        el = root.find(path)
        if el is not None and text_without_notes(el).strip():
            title = text_without_notes(el).strip().split("\n")[0]
            break
    articles: dict[str, dict] = {}
    duplicates: list[str] = []
    for art in root.iter(AKN + "article"):
        num_el = art.find(AKN + "num")
        num = norm_article_num(text_without_notes(num_el) if num_el is not None else "")
        if not num:
            eid = art.get("eId", "")
            m = re.search(r"art[_-]?([0-9]+[a-z]*)", eid)
            num = m.group(1) if m else ""
        if not num:
            continue
        heading_el = art.find(AKN + "heading")
        heading = text_without_notes(heading_el) if heading_el is not None else ""
        paras: dict[str, str] = {}
        for i, p in enumerate(art.findall(AKN + "paragraph"), 1):
            pnum_el = p.find(AKN + "num")
            pnum = (text_without_notes(pnum_el) if pnum_el is not None else "").strip()
            pnum = re.sub(r"^(Abs\.?|al\.?|cpv\.?|§)\s*", "", pnum).strip() or str(i)
            paras[pnum] = text_without_notes(p)
        text = text_without_notes(art)
        if num in articles:
            duplicates.append(num)
            # keep the first, record the second's text under a suffixed key
            articles[num + "#2"] = {"heading": heading, "paragraphs": paras, "text": text}
        else:
            articles[num] = {"heading": heading, "paragraphs": paras, "text": text}
    return {"title": title, "articles": articles, "duplicates": duplicates}


def main() -> int:
    acts = load_acts()
    if not acts:
        print("no company/acts/*.json found")
        return 1
    works = {a["sr"]: resolve_work(a["sr"]) for a in acts}
    manifests = xml_manifestations(works)
    sources = {
        "generated_at": dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds"),
        "audit_date": TODAY,
        "method": "Fedlex SPARQL work + XML manifestation lookup; latest dateApplicability <= audit date per language; sha256 of each XML file",
        "acts": {},
    }
    CACHE_DIR.mkdir(parents=True, exist_ok=True)
    REGISTRY_DIR.mkdir(parents=True, exist_ok=True)
    for act in acts:
        sr = act["sr"]
        work = works[sr]
        per_lang = manifests.get(work, {})
        if "de" not in per_lang:
            print("SKIP %s: no German XML manifestation" % sr)
            continue
        record = {
            "eli": work.replace("https://fedlex.data.admin.ch/", "https://www.fedlex.admin.ch/"),
            "title": "",
            "languages": {},
        }
        parsed_texts = {}
        for lang, (date_app, url) in sorted(per_lang.items()):
            out = CACHE_DIR / "xml" / sr / (lang + ".xml")
            if out.exists() and out.stat().st_size > 100:
                raw = out.read_bytes()
            else:
                raw = http_get(url)
                out.parent.mkdir(parents=True, exist_ok=True)
                out.write_bytes(raw)
            sha = hashlib.sha256(raw).hexdigest()
            parsed = parse_akn(raw, lang)
            parsed_texts[lang] = parsed
            record["languages"][lang] = {
                "version": date_app,
                "url": url,
                "sha256": sha,
                "bytes": len(raw),
                "articles": len(parsed["articles"]),
                "duplicates": parsed["duplicates"],
            }
            (CACHE_DIR / "parsed").mkdir(parents=True, exist_ok=True)
            (CACHE_DIR / "parsed" / ("%s.%s.json" % (sr, lang))).write_text(
                json.dumps(parsed, ensure_ascii=False), encoding="utf-8"
            )
        de = parsed_texts["de"]
        record["title"] = de["title"]
        record["articleList"] = sorted(de["articles"], key=_article_key)
        div = {}
        base = set(de["articles"])
        for lang in ("fr", "it"):
            if lang in parsed_texts:
                other = set(parsed_texts[lang]["articles"])
                div[lang] = {
                    "missing": sorted(base - other, key=_article_key),
                    "extra": sorted(other - base, key=_article_key),
                }
        record["divergences"] = div
        sources["acts"][sr] = record
        print(
            "%s: %s, DE version %s, %d articles (FR %s, IT %s)"
            % (
                sr,
                record["title"][:70],
                record["languages"]["de"]["version"],
                len(record["articleList"]),
                record["languages"].get("fr", {}).get("version", "-"),
                record["languages"].get("it", {}).get("version", "-"),
            )
        )
    SOURCES_PATH.write_text(json.dumps(sources, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print("wrote", SOURCES_PATH)
    return 0


def _article_key(a: str):
    m = re.match(r"(\d+)(.*)", a)
    return (int(m.group(1)), m.group(2)) if m else (10 ** 9, a)


if __name__ == "__main__":
    sys.exit(main())
