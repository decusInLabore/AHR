# bulkRNAseq-prep-GEO-download

Public FASTQs of a GEO series onto the shared filesystem, verified and named by biological sample: GEO SOFT + ENA
run report -> manifest (sandbox), Slurm array download with md5 and read-count checks (cluster), verified manifest.
General module, reusable in any project. Rules: `SKILL.md`.

| file | purpose |
|---|---|
| `scripts/geo_resolve.py` | GSE -> GSM/SRX/SRR, writes `<GSE>.geo_samples.tsv` + `<GSE>.download_manifest.tsv` |
| `scripts/run_geo_download.sh` | login-node submitter: network probe -> array download -> verification |
| `scripts/download_fastq.sh` | array task: fetch, md5, concatenate runs, count reads (sra-tools fallback) |
| `scripts/verify_downloads.py` | writes `<GSE>.download_manifest.verified.tsv`, fails on any problem |
| `examples/` | the GSE140292 manifests of project RN19010 |

    python3 scripts/geo_resolve.py GSE140292 --outdir <project>/data/fastq
    ssh <user>@<login node> "GSE=GSE140292 OUTDIR=... SKILL_SCRIPTS=... LOGDIR=... bash .../run_geo_download.sh"
