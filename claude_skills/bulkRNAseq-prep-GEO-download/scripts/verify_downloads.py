#!/usr/bin/env python3
"""verify_downloads.py - collect the per-sample status files of download_fastq.sh into the verified manifest
(skill bulkRNAseq-prep-GEO-download).

    python3 verify_downloads.py <GSE>.download_manifest.tsv <OUTDIR>

Writes <OUTDIR>/<GSE>.download_manifest.verified.tsv: one row per sample x read with the local path, reads
counted, reads expected (ENA read_count summed over runs), md5 of the local file, the source runs and the state.
Exit 1 if any sample is missing or any check failed.
"""
import csv, sys
from pathlib import Path

man, outdir = Path(sys.argv[1]), Path(sys.argv[2])
rows = list(csv.DictReader(open(man), delimiter="\t"))
gse = rows[0]["GSE"]
samples = list(dict.fromkeys(r["sample_name"] for r in rows))
out, bad = [], []
for s in samples:
    st = outdir / ".status" / f"{s}.tsv"
    if not st.exists():
        bad.append(f"{s}: no status file"); continue
    for line in st.read_text().splitlines():
        f = line.split("\t")
        if len(f) < 7:
            bad.append(f"{s}: {line}"); continue
        src = [r for r in rows if r["sample_name"] == s and r["read"] == f[1]]
        out.append({"GSE": gse, "GSM": src[0]["GSM"], "sample_name": s, "read": f[1], "fastq": f[2],
                    "reads_counted": f[3], "reads_expected": f[4], "md5_local": f[5], "state": f[6],
                    "SRR": ";".join(r["SRR"] for r in src), "md5_ena": ";".join(r["md5"] for r in src),
                    "url": ";".join(r["url"] for r in src)})
        if f[6] != "OK":
            bad.append(f"{s} {f[1]}: {f[6]}")
cols = ["GSE", "GSM", "sample_name", "read", "fastq", "reads_counted", "reads_expected", "md5_local", "state",
        "SRR", "md5_ena", "url"]
dst = outdir / f"{gse}.download_manifest.verified.tsv"
with open(dst, "w", newline="") as fh:
    w = csv.DictWriter(fh, cols, delimiter="\t", lineterminator="\n"); w.writeheader(); w.writerows(out)
print(f"{len(samples)} samples, {len(out)} files, OK: {sum(o['state'] == 'OK' for o in out)}; wrote {dst}")
if bad:
    print("PROBLEMS:\n  " + "\n  ".join(bad)); sys.exit(1)
