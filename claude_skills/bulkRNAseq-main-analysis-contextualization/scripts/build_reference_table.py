#!/usr/bin/env python3
"""Build references.tsv and the DOI retrieval list for the literature-context chapter
(skill bulkRNAseq-main-analysis-contextualization).

Input  <ctx>/refs_input.tsv : key, doi, why   (one row per included publication; doi or 'PMID:<n>')
Reads  <ctx>/sources/<key>.txt if present. Its first line must be a header
       '# source: <where the text came from> | access: full_text|preprint_version|abstract_only'
preprint_version = full text of a preprint whose journal version was not read: usable for quotes,
       but listed for retrieval so the published version can be checked.
Writes <ctx>/references.tsv, <ctx>/<project>.doi_retrieval_list.tsv
For a reference without a stored source, the Europe PMC abstract is fetched (curl) and stored with
access abstract_only; if nothing can be fetched the reference is 'not_accessed'.
Metadata always comes from Europe PMC - never typed by hand.
"""
import argparse, csv, json, os, re, subprocess, sys, urllib.parse


def epmc(query):
    url = ("https://www.ebi.ac.uk/europepmc/webservices/rest/search?format=json&resultType=core&pageSize=5&query="
           + urllib.parse.quote(query))
    out = subprocess.run(["curl", "-s", "--max-time", "60", url], capture_output=True, text=True).stdout
    try:
        res = json.loads(out)["resultList"]["result"]
    except Exception:
        return None
    return res[0] if res else None


def strip(s):
    return re.sub(r"<[^>]+>", "", s or "").strip()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("ctx")
    ap.add_argument("--project", required=True)
    a = ap.parse_args()
    src_dir = os.path.join(a.ctx, "sources")
    os.makedirs(src_dir, exist_ok=True)
    rows = list(csv.DictReader(open(os.path.join(a.ctx, "refs_input.tsv")), delimiter="\t"))
    refs, retrieve = [], []
    for r in rows:
        key, ident = r["key"].strip(), r["doi"].strip()
        q = f"EXT_ID:{ident[5:]}" if ident.upper().startswith("PMID:") else f'DOI:"{ident}"'
        m = epmc(q)
        if m is None:
            print(f"WARN {key}: no Europe PMC record for {ident}", file=sys.stderr)
            m = {}
        doi = m.get("doi", ident if not ident.upper().startswith("PMID:") else "")
        src = m.get("source", "")
        ptypes = json.dumps(m.get("pubTypeList", {})).lower()
        typ = "preprint" if src == "PPR" else ("review" if "review" in ptypes else "article")
        path = os.path.join(src_dir, f"{key}.txt")
        access = "not_accessed"
        if os.path.exists(path):
            head = open(path, encoding="utf-8", errors="replace").readline()
            mm = re.search(r"access:\s*(full_text|preprint_version|abstract_only)", head)
            access = mm.group(1) if mm else "abstract_only"
        elif strip(m.get("abstractText")):
            with open(path, "w", encoding="utf-8") as fh:
                fh.write(f"# source: Europe PMC abstract ({m.get('source', '')}:{m.get('id', '')}) | access: abstract_only\n")
                fh.write(strip(m.get("title")) + "\n\n" + strip(m.get("abstractText")) + "\n")
            access = "abstract_only"
        journal = (m.get("journalInfo") or {}).get("journal", {}).get("title", "")
        if typ == "preprint" and not journal:
            journal = "preprint (not peer reviewed)"
        authors = m.get("authorString", "")
        ref = dict(key=key, authors=authors, first_author=authors.split(",")[0].strip(),
                   year=m.get("pubYear", ""), title=strip(m.get("title")), journal=journal, doi=doi,
                   pmid=m.get("pmid", ""), type=typ, access=access, why=r.get("why", ""))
        refs.append(ref)
        if access != "full_text":
            retrieve.append(dict(key=key, doi=doi, link=f"https://doi.org/{doi}" if doi else "", title=ref["title"],
                                 year=ref["year"], journal=journal, current_access=access, why=r.get("why", "")))
    cols = list(refs[0].keys())
    with open(os.path.join(a.ctx, "references.tsv"), "w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, cols, delimiter="\t")
        w.writeheader()
        w.writerows(refs)
    with open(os.path.join(a.ctx, f"{a.project}.doi_retrieval_list.tsv"), "w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, ["key", "doi", "link", "title", "year", "journal", "current_access", "why"], delimiter="\t")
        w.writeheader()
        w.writerows(retrieve)
    n = {k: sum(x["access"] == k for x in refs) for k in ("full_text", "preprint_version", "abstract_only", "not_accessed")}
    print(f"{len(refs)} references: {n}; {len(retrieve)} on the retrieval list")


if __name__ == "__main__":
    main()
