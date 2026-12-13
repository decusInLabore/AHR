#!/usr/bin/env python3
"""geo_resolve.py - resolve a GEO series to a per-run FASTQ download manifest (skill bulkRNAseq-prep-GEO-download).

    python geo_resolve.py GSE140292 --outdir <project>/data/fastq [--name-col title] [--rename-map map.tsv]
                          [--include-regex REGEX] [--exclude-regex REGEX]

Steps
  1. GEO SOFT (acc.cgi, form=text): series record -> SuperSeries check, SRA study (SRP), BioProject;
     sample records -> GSM, title, source name, characteristics, SRX.
  2. ENA portal filereport for the SRA study -> one row per run: SRR, SRX, layout, read_count, base_count,
     fastq_ftp / fastq_md5 / fastq_bytes (ENA serves SRA runs as ready-made fastq.gz with md5 sums).
  3. Join on SRX (the GSM -> SRX relation of GEO), derive the target sample name, write
       <GSE>.geo_samples.tsv        one row per GSM incl. all characteristics (input of the design skill)
       <GSE>.download_manifest.tsv  one row per run, the input of download_fastq.sh
Only KB-sized metadata is fetched; run it in the sandbox. The FASTQ download itself is a Slurm job.
Exit codes: 0 ok, 2 SuperSeries (lists SubSeries, choose one), 3 runs without an ENA FASTQ (fallback needed).
"""
import argparse, csv, io, re, sys, time, urllib.parse, urllib.request
from pathlib import Path

GEO = "https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc={acc}&targ={targ}&form=text&view={view}"
ENA = ("https://www.ebi.ac.uk/ena/portal/api/filereport?accession={acc}&result=read_run&format=tsv&fields="
       "run_accession,experiment_accession,sample_accession,secondary_sample_accession,sample_alias,sample_title,"
       "library_layout,library_strategy,library_source,instrument_model,read_count,base_count,"
       "fastq_ftp,fastq_md5,fastq_bytes,submitted_ftp,sra_ftp")


def fetch(url, tries=6):
    """curl first (honours the site proxy and CA bundle), urllib as fallback (SSL_CERT_FILE / REQUESTS_CA_BUNDLE)."""
    import os, shutil, ssl, subprocess
    for i in range(tries):
        try:
            if shutil.which("curl"):
                r = subprocess.run(["curl", "-sSfL", "--max-time", "180", url], capture_output=True, check=True)
                return r.stdout.decode("utf-8", "replace").replace("\r", "")
            ca = os.environ.get("SSL_CERT_FILE") or os.environ.get("REQUESTS_CA_BUNDLE")
            ctx = ssl.create_default_context(cafile=ca) if ca else None
            with urllib.request.urlopen(url, timeout=180, context=ctx) as r:
                return r.read().decode("utf-8", "replace").replace("\r", "")
        except Exception as e:  # noqa: BLE001 - network: retry with back-off
            if i == tries - 1:
                raise SystemExit(f"failed to fetch {url}: {e}")
            time.sleep(min(60, 10 * (i + 1)))  # ENA/GEO hiccups are usually brief


def parse_soft(txt, entity):
    """-> list of dicts, one per ^ENTITY block; repeated keys become lists."""
    out = []
    for blk in txt.split(f"^{entity} = ")[1:]:
        lines = blk.split("\n"); rec = {"accession": lines[0].strip()}
        for l in lines[1:]:
            if not l.startswith("!") or " = " not in l:
                continue
            k, v = l[1:].split(" = ", 1)
            rec.setdefault(k, []).append(v.strip())
        out.append(rec)
    return out


def safe_name(s):
    s = re.sub(r"[^A-Za-z0-9_.-]+", "_", s.strip()).strip("_")
    return ("S" + s) if s[:1].isdigit() else s   # house rule: sample names never start with a digit


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("gse"); ap.add_argument("--outdir", required=True)
    ap.add_argument("--name-col", default="title", help="GSM field used as target sample name (title|source_name|accession)")
    ap.add_argument("--rename-map", help="TSV with columns GSM, sample_name - overrides --name-col")
    ap.add_argument("--include-regex"); ap.add_argument("--exclude-regex")
    a = ap.parse_args()
    out = Path(a.outdir); out.mkdir(parents=True, exist_ok=True)

    series = parse_soft(fetch(GEO.format(acc=a.gse, targ="self", view="quick")), "SERIES")
    if not series:
        raise SystemExit(f"{a.gse}: no series record returned")
    s = series[0]; rel = s.get("Series_relation", [])
    subs = [r.split(":", 1)[1].strip() for r in rel if r.startswith("SuperSeries of")]
    if subs:
        print(f"{a.gse} is a SuperSeries of {', '.join(subs)} - resolve the SubSeries that holds the samples.")
        sys.exit(2)
    srp = [re.search(r"term=(\S+)", r).group(1) for r in rel if r.startswith("SRA:")]
    bioproject = [r.rsplit("/", 1)[-1] for r in rel if r.startswith("BioProject:")]
    print(f"{a.gse}: {s.get('Series_title', [''])[0]}")
    print(f"  SRA study {srp}  BioProject {bioproject}  samples {len(s.get('Series_sample_id', []))}")

    gsms = parse_soft(fetch(GEO.format(acc=a.gse, targ="gsm", view="brief")), "SAMPLE")
    samples = []
    for g in gsms:
        ch = {}
        for c in g.get("Sample_characteristics_ch1", []):
            k, _, v = c.partition(": "); ch[k.strip()] = v.strip()
        srx = [re.search(r"term=(SRX\d+)", r).group(1) for r in g.get("Sample_relation", []) if "term=SRX" in r]
        samples.append({"GSM": g["accession"], "title": g.get("Sample_title", [""])[0],
                        "source_name": g.get("Sample_source_name_ch1", [""])[0],
                        "organism": g.get("Sample_organism_ch1", [""])[0],
                        "molecule": g.get("Sample_molecule_ch1", [""])[0],
                        "library_strategy": g.get("Sample_library_strategy", [""])[0],
                        "instrument": g.get("Sample_instrument_model", [""])[0],
                        "description": " | ".join(g.get("Sample_description", [])),
                        "SRX": ";".join(srx), **{"char_" + k: v for k, v in ch.items()}})
    if a.include_regex:
        samples = [x for x in samples if re.search(a.include_regex, x["title"])]
    if a.exclude_regex:
        samples = [x for x in samples if not re.search(a.exclude_regex, x["title"])]

    rmap = {}
    if a.rename_map:
        with open(a.rename_map) as fh:
            rmap = {r["GSM"]: r["sample_name"] for r in csv.DictReader(fh, delimiter="\t")}
    for x in samples:
        x["sample_name"] = safe_name(rmap.get(x["GSM"]) or (x["GSM"] if a.name_col == "accession" else x[a.name_col]))
    names = [x["sample_name"] for x in samples]
    dup = {n for n in names if names.count(n) > 1}
    if dup:
        raise SystemExit(f"duplicate target sample names {sorted(dup)} - pass --rename-map")

    runs = []
    for acc in (srp or bioproject):
        runs += list(csv.DictReader(io.StringIO(fetch(ENA.format(acc=urllib.parse.quote(acc)))), delimiter="\t"))
    by_srx = {}
    for r in runs:
        by_srx.setdefault(r["experiment_accession"], []).append(r)

    keys = sorted({k for x in samples for k in x}, key=lambda k: (k.startswith("char_"), k))
    first = ["GSM", "sample_name", "title", "source_name", "SRX"]
    keys = first + [k for k in keys if k not in first]
    with open(out / f"{a.gse}.geo_samples.tsv", "w", newline="") as fh:
        w = csv.DictWriter(fh, keys, delimiter="\t", extrasaction="ignore", lineterminator="\n"); w.writeheader(); w.writerows(samples)

    man, missing = [], []
    for x in samples:
        for srx in x["SRX"].split(";"):
            for r in sorted(by_srx.get(srx, []), key=lambda r: r["run_accession"]):
                urls = [u for u in r["fastq_ftp"].split(";") if u]
                md5s = r["fastq_md5"].split(";"); sizes = r["fastq_bytes"].split(";")
                files = list(zip(urls, md5s, sizes))
                if r["library_layout"] == "PAIRED":
                    files = [f for f in files if re.search(r"_[12]\.fastq\.gz$", f[0])]   # drop orphan reads file
                if not files:
                    missing.append(r["run_accession"])
                for i, (u, m, b) in enumerate(files, 1):
                    man.append({"GSE": a.gse, "GSM": x["GSM"], "sample_name": x["sample_name"], "SRX": srx,
                                "SRR": r["run_accession"], "layout": r["library_layout"],
                                "read": f"R{i}" if r["library_layout"] == "PAIRED" else "R1",
                                "read_count": r["read_count"], "base_count": r["base_count"],
                                "url": "https://" + u if not u.startswith("http") else u, "md5": m, "bytes": b,
                                "instrument": r["instrument_model"]})
            if not by_srx.get(srx):
                missing.append(srx)
    cols = ["GSE", "GSM", "sample_name", "SRX", "SRR", "layout", "read", "read_count", "base_count", "url", "md5", "bytes", "instrument"]
    with open(out / f"{a.gse}.download_manifest.tsv", "w", newline="") as fh:
        w = csv.DictWriter(fh, cols, delimiter="\t", lineterminator="\n"); w.writeheader(); w.writerows(man)

    n_s = len({m["sample_name"] for m in man}); gb = sum(int(m["bytes"] or 0) for m in man) / 1e9
    lay = sorted({m["layout"] for m in man}); rc = sorted({m["read_count"] for m in man})
    print(f"  samples {len(samples)}  with FASTQ {n_s}  runs {len({m['SRR'] for m in man})}  files {len(man)}  {gb:.1f} GB  layout {lay}")
    if len(rc) == 1 and len(man) > 2:
        print(f"  NOTE: every run has exactly {rc[0]} reads - the submitter probably downsampled; say so in the methods.")
    print(f"  wrote {out / (a.gse + '.geo_samples.tsv')} and {out / (a.gse + '.download_manifest.tsv')}")
    if missing:
        print(f"  WARNING: no ENA fastq for {sorted(set(missing))} - use the sra-tools fallback (SKILL.md)")
        sys.exit(3)


if __name__ == "__main__":
    main()
