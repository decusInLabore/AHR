#!/usr/bin/env python3
"""geo_design_review.py - draft a bulk RNA-seq design sheet from GEO sample records for analyst review
(skill bulkRNAseq-prep-create-design-file-from-GEO).

    python3 geo_design_review.py --geo <GSE>.geo_samples.tsv --out <repo>/design/<GSE>.geo_design_review.tsv
        [--value-map map.json] [--factor-name 'cell type=CellType'] [--drop-char KEY ...]
        [--legacy legacy.tsv --legacy-key sample.id --legacy-cols 'sampleID,original.sample.id:original.sample.name']
        [--comparisons comps.json] [--group-regex '_\\d+$'] [--no-lrt]

Input  <GSE>.geo_samples.tsv from bulkRNAseq-prep-GEO-download (GSM, sample_name, title, source_name, SRX,
       char_<key> columns).
Output (1) the review sheet, one row per sample in GEO order, in the base-sheet layout that
       bulkRNAseq-main-create-design-file/scripts/create_design_files.py reads (sampleID, sample.id,
       original.sample.name, f_*, LRT_*, comp_*) plus provenance (GSM, SRX, constant characteristics);
       (2) <out>.md, the summary to show the analyst: factors and levels, group sizes, every comparison with n,
       constant characteristics, warnings.
Nothing is written into the project's design table: the analyst approves the review sheet first.

Factors   every characteristic that varies across the selected samples becomes f_<Name> (Name = CamelCase of the
          key unless --factor-name is given); constant ones are reported as study-wide metadata. Values: the
          --value-map, else the GEO value with a trailing "(...)" removed.
Groups    sample.group = sample_name with --group-regex removed (default: trailing _<replicate number>); every group
          must map to exactly one factor combination, otherwise the script stops.
Contrasts --comparisons JSON: [{"numerator": "<group>", "reference": "<group>"}, ...] (explicit, preferred), else
          proposals: for every 2-level factor, numerator vs reference within each level of the other factors
          (reference = the level matching CONTROL_RE). Proposals are a starting point, never final.
"""
import argparse, csv, json, re, sys
from collections import Counter, OrderedDict

CONTROL_RE = re.compile(r"(^|\b|_)(control|ctrl|vehicle|wt|wild[ -]?type|untreated|mock|naive|corn oil|pbs|dmso|"
                        r"non[-_ ]?\w+|negative|neg|baseline|sham)(\b|$)", re.I)


def camel(s):
    return "".join(w[:1].upper() + w[1:] for w in re.split(r"[^A-Za-z0-9]+", s) if w)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--geo", required=True); ap.add_argument("--out", required=True)
    ap.add_argument("--value-map", help='JSON {"f_Name": {"GEO value": "short value"}}')
    ap.add_argument("--factor-name", action="append", default=[], help="'<char key>=<FactorName>'")
    ap.add_argument("--drop-char", action="append", default=[], help="characteristic key not to use as a factor")
    ap.add_argument("--legacy"); ap.add_argument("--legacy-key", default="sample.id")
    ap.add_argument("--legacy-cols", default="sampleID", help="'col[:newname],...' carried from the legacy table")
    ap.add_argument("--comparisons"); ap.add_argument("--group-regex", default=r"_\d+$")
    ap.add_argument("--no-lrt", action="store_true")
    a = ap.parse_args()

    rows = [OrderedDict((k, (v or "").strip()) for k, v in r.items())
            for r in csv.DictReader(open(a.geo, encoding="utf-8-sig"), delimiter="\t")]
    if not rows:
        sys.exit("no samples in " + a.geo)
    vmap = json.load(open(a.value_map)) if a.value_map else {}
    fname = dict(x.split("=", 1) for x in a.factor_name)
    warn = []

    chars = [k for k in rows[0] if k.startswith("char_")]
    varying = [k for k in chars if len({r[k] for r in rows}) > 1 and k[5:] not in a.drop_char]
    constant = {k[5:]: rows[0][k] for k in chars if k not in varying}
    for c in ("organism", "molecule", "library_strategy", "instrument"):
        if c in rows[0] and len({r[c] for r in rows}) == 1:
            constant[c] = rows[0][c]
    factors = OrderedDict()
    for k in varying:
        f = "f_" + fname.get(k[5:], camel(k[5:]))
        factors[f] = k
    if not factors:
        warn.append("no characteristic varies across samples - factors must be given by hand")

    out = []
    for r in rows:
        o = OrderedDict()
        o["sampleID"] = r["GSM"]
        o["sample.id"] = r["sample_name"]
        o["original.sample.name"] = r.get("title", "")
        o["sample.group"] = re.sub(a.group_regex, "", r["sample_name"])
        for f, k in factors.items():
            v = r[k]; o[f] = vmap.get(f, {}).get(v, re.sub(r"\s*\([^)]*\)\s*$", "", v))
        out.append(o)

    if a.legacy:
        spec = [(c.split(":")[0], c.split(":")[-1]) for c in a.legacy_cols.split(",") if c]
        leg = {}
        with open(a.legacy, encoding="utf-8-sig") as fh:
            for r in csv.DictReader(fh, delimiter="\t"):
                r = {k.strip().strip('"'): (v or "").strip().strip('"') for k, v in r.items()}
                leg[r[a.legacy_key]] = r
        for o in out:
            l = leg.get(o["sample.id"])
            if l is None:
                warn.append(f"{o['sample.id']}: not in the legacy table ({a.legacy_key})"); continue
            for src, dst in spec:
                o[dst] = l.get(src, "")

    # group <-> factor-combination consistency
    combo = {}
    for o in out:
        key = tuple(o[f] for f in factors)
        if combo.setdefault(o["sample.group"], key) != key:
            sys.exit(f"group {o['sample.group']} spans several factor combinations - fix --group-regex or the value map")
    gsize = Counter(o["sample.group"] for o in out)

    if not a.no_lrt:
        for f in factors:
            for o in out:
                o["LRT_" + f[2:]] = o[f]

    comps = []
    if a.comparisons:
        comps = [(c["numerator"], c["reference"]) for c in json.load(open(a.comparisons))]
    else:
        fl = list(factors)
        for i, f in enumerate(fl):
            levels = list(OrderedDict.fromkeys(o[f] for o in out))
            if len(levels) != 2:
                if len(levels) > 2:
                    warn.append(f"{f} has {len(levels)} levels - no automatic proposal, give --comparisons")
                continue
            ref = [l for l in levels if CONTROL_RE.search(l)]
            ref = ref[0] if len(ref) == 1 else levels[1]
            num = [l for l in levels if l != ref][0]
            others = [g for g in fl if g != f]
            strata = list(OrderedDict.fromkeys(tuple(o[g] for g in others) for o in out))
            for s in strata:
                def grp(level):
                    gs = {o["sample.group"] for o in out if o[f] == level and tuple(o[g] for g in others) == s}
                    return gs.pop() if len(gs) == 1 else None
                gn, gr = grp(num), grp(ref)
                if gn and gr:
                    comps.append((gn, gr))
    for n, (gn, gr) in enumerate(comps, 1):
        for g in (gn, gr):
            if g not in gsize:
                sys.exit(f"comparison {n}: unknown group {g}; groups are {sorted(gsize)}")
        for o in out:
            o[f"comp_{n}"] = "1_" + gn if o["sample.group"] == gn else "2_" + gr if o["sample.group"] == gr else ""
    for o, r in zip(out, rows):
        o["GSM"] = r["GSM"]; o["SRX"] = r.get("SRX", "")

    cols = list(OrderedDict.fromkeys(k for o in out for k in o))
    with open(a.out, "w", newline="") as fh:
        w = csv.DictWriter(fh, cols, delimiter="\t", lineterminator="\n"); w.writeheader(); w.writerows(out)

    md = [f"# Design review - {a.geo}", "", f"{len(out)} samples, {len(gsize)} groups, {len(factors)} factors.", "",
          "## Factors", "", "| factor | GEO characteristic | levels (n) |", "|---|---|---|"]
    for f, k in factors.items():
        lv = Counter(o[f] for o in out)
        md.append(f"| `{f}` | {k[5:]} | " + ", ".join(f"{l} ({c})" for l, c in lv.items()) + " |")
    md += ["", "## Groups", "", "| sample.group | " + " | ".join(factors) + " | n |", "|---|" + "---|" * (len(factors) + 1)]
    for g, n in gsize.items():
        md.append(f"| `{g}` | " + " | ".join(combo[g]) + f" | {n} |")
    md += ["", "## Comparisons (" + ("explicit" if a.comparisons else "PROPOSED - confirm with the analyst") + ")", "",
           "| column | numerator `1_` | reference `2_` | n |", "|---|---|---|---|"]
    for n, (gn, gr) in enumerate(comps, 1):
        md.append(f"| `comp_{n}` | `1_{gn}` | `2_{gr}` | {gsize[gn]} / {gsize[gr]} |")
    if not a.no_lrt:
        md += ["", "LRT columns: " + ", ".join(f"`LRT_{f[2:]}`" for f in factors)]
    md += ["", "## Constant characteristics (study-wide metadata)", ""] + [f"- {k}: {v}" for k, v in constant.items()]
    if warn:
        md += ["", "## Warnings", ""] + [f"- {x}" for x in warn]
    open(a.out.rsplit(".", 1)[0] + ".md", "w").write("\n".join(md) + "\n")
    print("\n".join(md))


if __name__ == "__main__":
    main()
