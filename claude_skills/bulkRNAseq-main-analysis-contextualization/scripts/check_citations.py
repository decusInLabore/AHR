#!/usr/bin/env python3
"""Anti-hallucination check for the literature-context chapter
(skill bulkRNAseq-main-analysis-contextualization). Exit code 1 on any error.

Checks: every claims.tsv row (except register this_dataset) cites keys present in references.tsv; every
published claim carries a quote that occurs verbatim (case and whitespace normalised, typographic quotes and
dashes unified) in sources/<key>.txt; no claim rests on a not_accessed reference; abstract-only claims are
reported; every [ref:key] marker in the chapter resolves and is not a not_accessed reference.
"""
import argparse, csv, json, os, re, sys


def norm(s):
    for a, b in (("\u2019", "'"), ("\u2018", "'"), ("\u201c", '"'), ("\u201d", '"'), ("\u2013", "-"),
                 ("\u2014", "-"), ("\u2010", "-"), ("\u2011", "-"), ("\u00a0", " "), ("\u2009", " ")):
        s = s.replace(a, b)
    # strip real markup tags only; a bare "<" in text (e.g. "P < 0.06") must not swallow the sentence
    s = re.sub(r"</?[A-Za-z][A-Za-z0-9:-]*(\s[^<>]{0,300})?/?>", "", s)
    return re.sub(r"\s+", " ", s).strip().lower()


def variants(s):
    """PDF text wraps words at line ends: try both 'neu-\nrons' -> 'neurons' and 'cell-\ndependent' -> 'cell-dependent'."""
    return {norm(re.sub(r"-\s*\n\s*", "", s)), norm(re.sub(r"-\s*\n\s*", "-", s)), norm(s)}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("ctx")
    ap.add_argument("--chapter")
    a = ap.parse_args()
    refs = {r["key"]: r for r in csv.DictReader(open(os.path.join(a.ctx, "references.tsv"), encoding="utf-8"), delimiter="\t")}
    claims = list(csv.DictReader(open(os.path.join(a.ctx, "claims.tsv"), encoding="utf-8"), delimiter="\t"))
    errors, notes = [], []
    for c in claims:
        cid, key, quote, reg = c["claim_id"], (c.get("ref_key") or "").strip(), (c.get("quote") or "").strip(), c.get("register", "")
        if reg == "this_dataset":
            continue
        keys = [k.strip() for k in key.split(";") if k.strip()]
        if not keys:
            errors.append(f"{cid}: no reference key")
        for k in keys:
            if k not in refs:
                errors.append(f"{cid}: reference key '{k}' not in references.tsv")
                continue
            if refs[k]["access"] == "not_accessed":
                errors.append(f"{cid}: rests on not_accessed reference {k}")
            elif refs[k]["access"] == "abstract_only":
                notes.append(f"{cid}: abstract-only source {k} - marked '(abstract only)' in the chapter")
            elif refs[k]["access"] == "preprint_version":
                notes.append(f"{cid}: quoted from the preprint version of {k} - check against the published version")
        if reg == "published":
            if not quote:
                errors.append(f"{cid}: published claim without a verbatim quote")
                continue
            if not keys or keys[0] not in refs:
                continue
            p = os.path.join(a.ctx, "sources", f"{keys[0]}.txt")
            if not os.path.exists(p):
                errors.append(f"{cid}: no stored source text for {keys[0]}")
                continue
            src_text = open(p, encoding="utf-8", errors="replace").read()
            if not any(norm(quote.strip('"')) in v for v in variants(src_text)):
                errors.append(f"{cid}: quote NOT found verbatim in sources/{keys[0]}.txt: \"{quote[:80]}\"")
            if len(quote.split()) > 30:
                notes.append(f"{cid}: quote has {len(quote.split())} words - shorten (rule: under ~25)")
    used = set()
    if a.chapter:
        txt = open(a.chapter, encoding="utf-8").read()
        for k in re.findall(r"\[ref:([A-Za-z0-9_\-]+)\]", txt):
            used.add(k)
            if k not in refs:
                errors.append(f"chapter: marker [ref:{k}] does not resolve")
            elif refs[k]["access"] == "not_accessed":
                errors.append(f"chapter: [ref:{k}] cites a not_accessed reference")
    res = dict(n_references=len(refs), n_claims=len(claims), errors=errors, notes=notes,
               chapter_keys=sorted(used), access={k: v["access"] for k, v in refs.items()})
    json.dump(res, open(os.path.join(a.ctx, "check_citations.json"), "w"), indent=1)
    for e in errors:
        print("ERROR", e)
    for n in notes:
        print("NOTE ", n)
    print(f"{'FAILED' if errors else 'PASSED'}: {len(claims)} claims, {len(refs)} references, {len(errors)} errors")
    sys.exit(1 if errors else 0)


if __name__ == "__main__":
    main()
