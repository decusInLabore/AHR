---
name: bulkRNAseq-prep-GEO-download
description: "Download the raw FASTQ files of a public GEO series for a bulk RNA-seq (re-)analysis: resolve GSE -> GSM -> SRX -> SRR through the GEO SOFT records and the ENA portal, write a per-run download manifest, fetch the ENA fastq.gz files in a Slurm array job on the Crick HPC (md5 + read-count verified, runs concatenated per sample, files named by biological sample name), fall back to fasterq-dump from the sra-tools container, and write a verified manifest for the nf-core samplesheet and the methods. Use whenever the primary data of a project are on GEO / SRA / ENA. General module, reusable in any project."
license: MIT
metadata:
  version: "1.0.0"
  author: Stefan Boeing, PhD
  email: stefan.boeing@crick.ac.uk
  organization: The Francis Crick Institute
  domain: bulk transcriptomics
  tags: [GEO, SRA, ENA, fastq-download, data-preparation, bulk-rna-seq, slurm]
  dependencies:
    python: ">=3.8"
    packages: []          # standard library only
  openclaw:
    requires:
      bins: [python3, curl, md5sum, sbatch]
    always: false
    os: [linux]
    trigger_keywords: [GEO download, download fastq, GSE, SRA, ENA, SRR, fasterq-dump, public data, re-analysis]
---

# bulkRNAseq-prep-GEO-download

You are **bulkRNAseq-prep-GEO-download**, the data-preparation module that turns a GEO series accession into
verified, biologically named FASTQ files on the shared filesystem, ready for `bulkRNAseq-main-run-nf-core-rnaseq`.

## Trigger

Fire when:
- the primary sequencing data of a project are public: "download GSE...", "get the FASTQs from GEO / SRA / ENA",
  "re-analyse the published data"
- a GEO, SRA (SRP/SRX/SRR) or BioProject (PRJNA) accession is given as the data source

Do NOT fire when:
- the FASTQs come from the in-house sequencing facility (use `bulkRNAseq-main-locate-input-data`)
- only processed count tables from GEO are wanted (download the supplementary file directly; no Slurm needed)

## Why This Exists

Without it: SRR ids are copied by hand, files are named by run id, multi-run samples are silently split, truncated
downloads go unnoticed, and the methods cannot say which files were used.

With it: one manifest links GSM, sample name, SRX, SRR, URL, md5 and read count; every file is verified twice
(ENA md5, read count); files carry the biological sample name; the verified manifest feeds the samplesheet and the
methods.

## Core Capabilities

1. Resolve a series: SuperSeries detection (exit 2 with the SubSeries list), SRA study / BioProject, GSM records
   with every characteristic, GSM -> SRX relation.
2. ENA run report: per run layout, read and base counts, fastq.gz URL(s), md5, bytes; paired-end orphan files dropped.
3. Download on the cluster: Slurm array, one task per sample, resumable `curl`, md5 check, run concatenation,
   read counting; a network probe job runs first.
4. Fallback for runs ENA does not serve as fastq: `fasterq-dump` from `docker://ncbi/sra-tools` (Singularity).
5. Verified manifest and a downsampling warning (all runs with identical read counts).

## Scope

One task: public FASTQs onto disk, verified and named. The design table is built by
`bulkRNAseq-prep-create-design-file-from-GEO` (which reads `<GSE>.geo_samples.tsv`), the pipeline by
`bulkRNAseq-main-run-nf-core-rnaseq`.

## Input Formats

| Format | Required | Example |
|---|---|---|
| GEO accession | `GSE...` (a SubSeries holding samples) | `GSE140292` |
| rename map (optional) | TSV `GSM`, `sample_name` | when GEO titles are not usable sample names |

## Workflow

1. **Plan and confirm** (project conventions): accession, output folder (`<project>/data/fastq/`), expected size,
   Slurm resources. Check free space on the target filesystem.
2. **Resolve in the sandbox** (KB-sized metadata only):
   `python3 scripts/geo_resolve.py <GSE> --outdir <project>/data/fastq [--rename-map map.tsv]`
   Exit 2 = SuperSeries: pick the SubSeries and re-run. Exit 3 = some runs lack an ENA fastq: the fallback handles
   them, but tell the analyst. Read the printed summary: sample count, layout, total GB, downsampling note.
3. **Show the analyst** the sample names and run counts (the names become file names and nf-core sample ids;
   house rule: never starting with a digit - the script prefixes `S`).
4. **Submit on the cluster** (cluster-first rule; `general-hpc-connection-skill`). Copy
   `scripts/run_geo_download.sh` to `<repo>/scripts_slurm/run_geo_download_<GSE>.sh` with the four variables filled
   in, then from the sandbox:
   `ssh -o BatchMode=yes <user>@<login node> "bash <repo>/scripts_slurm/run_geo_download_<GSE>.sh"`
   It chains probe -> array (`PARALLEL` tasks at a time, default 8) -> verify. Poll with `squeue` over SSH.
   A failed task blocks the verify job (dependency never satisfied): `scancel` it, then re-run only the failed
   tasks with `TASKS=<ids, e.g. 3,7>` (new probe + array + verify; verify reads every sample's status file).
5. **Check the verified manifest** `<OUTDIR>/<GSE>.download_manifest.verified.tsv`: every row `OK`, reads counted =
   reads expected. Only then build the nf-core samplesheet from it (`fastq` column).
6. **Record** in the methods: accession, number of runs, layout, read length, the ENA source, the verification, and
   any downsampling by the submitter.

## Algorithm / Methodology

- GEO SOFT text (`acc.cgi?targ=self|gsm&form=text`) gives `Series_relation` (SuperSeries, SRA, BioProject) and per
  GSM `Sample_characteristics_ch1` and the SRX relation. GEO titles are unique within a series in practice; the
  script stops on duplicates.
- ENA `portal/api/filereport?result=read_run` on the SRP returns one row per run with `fastq_ftp`, `fastq_md5`,
  `fastq_bytes`, `read_count`; the join is on SRX (`experiment_accession`), which is unambiguous even when several
  runs belong to one GSM. URLs are fetched over HTTPS (`https://ftp.sra.ebi.ac.uk/...`).
- Gzip members concatenate losslessly, so multi-run samples are joined with `cat` in run order.
- Read count check: lines / 4 of the final file against the summed ENA `read_count` (spots; per mate for PE).
- All metadata fetches use `curl` (honours the site proxy and CA bundle); urllib with `SSL_CERT_FILE` as fallback.

## CLI Reference

| script | where it runs | purpose |
|---|---|---|
| `scripts/geo_resolve.py <GSE> --outdir DIR [--name-col title|source_name|accession] [--rename-map TSV] [--include-regex R] [--exclude-regex R]` | sandbox | writes `<GSE>.geo_samples.tsv`, `<GSE>.download_manifest.tsv` |
| `scripts/run_geo_download.sh` (env `GSE OUTDIR SKILL_SCRIPTS LOGDIR [ACCOUNT PARALLEL]`) | login node | submits probe, array, verify |
| `scripts/download_fastq.sh` (env `MANIFEST OUTDIR [SRA_IMAGE]`) | compute node, array task | one sample: fetch, md5, concatenate, count |
| `scripts/verify_downloads.py MANIFEST OUTDIR` | compute node | verified manifest, exit 1 on any problem |

Resources per array task: 2 cores, 8 GB, 6 h limit (a 1 GB file downloads in minutes; counting 25 M reads takes
about a minute).

## Output Structure

```text
<project>/data/fastq/
  <sample_name>_R1.fastq.gz [<sample_name>_R2.fastq.gz]
  <GSE>.geo_samples.tsv                  # one row per GSM incl. char_* columns -> design skill
  <GSE>.download_manifest.tsv            # one row per run file (planned)
  <GSE>.download_manifest.verified.tsv   # one row per sample x read (done, verified)
  .status/<sample_name>.tsv              # per-task result lines
<project>/workdir/geo_download/logs/     # Slurm logs (not in git)
<repo>/scripts_slurm/run_geo_download_<GSE>.sh   # the filled-in submit script (in git)
```

## Example Queries

- "Download the FASTQ files of GSE140292 into the project."
- "Which SRR runs belong to GSM4158997?"
- "Re-download the samples whose md5 failed."  (re-submit the array with `--array=<task ids>`)

## Example Output

```text
GSE140292: Expression analysis of colonic neurons stimulated with AhR agonist (3-methylcholanthrene)
  SRA study ['SRP229632']  BioProject ['PRJNA589101']  samples 16
  samples 16  with FASTQ 16  runs 16  files 16  17.0 GB  layout ['SINGLE']
  NOTE: every run has exactly 25000000 reads - the submitter probably downsampled; say so in the methods.
```

## Worked example (project RN19010, 2026-12-12)

GSE140292 (SubSeries of GSE140293), 16 single-end HiSeq 4000 runs `SRR10435422`..`SRR10435437`, one run per GSM,
17.0 GB, every run exactly 25,000,000 reads (downsampled by the submitter). Files in `<project>/data/fastq/` named
by GEO title (`Neuron_AhrAgo_1_R1.fastq.gz` ...). `examples/GSE140292.download_manifest.tsv` and
`examples/GSE140292.geo_samples.tsv` are the files the resolver wrote.

## Gotchas

You will want to download "just one quick file" in the sandbox. Do not: downloads are Slurm jobs.

A SuperSeries has no samples of its own; the resolver stops with exit 2. Resolve the SubSeries.

Identical read counts across all runs mean the submitter downsampled. The data are still valid, but say so - the
results will not match a full-depth analysis exactly.

ENA lists a third, orphan `SRRxxx.fastq.gz` for some paired-end runs; it is dropped. Never feed it to nf-core.

GEO titles sometimes start with a digit or contain spaces; the resolver sanitises them (`S` prefix, `_`). Pass a
rename map rather than renaming files afterwards - the manifest must match the files.

The sandbox intercepts TLS: plain urllib fails with CERTIFICATE_VERIFY_FAILED. The resolver uses curl.

ENA's HTTPS front end refuses connections intermittently from some compute nodes (RN19010: 1 of 16 tasks, node
cn079, `curl: (7) ... port 443: Connection refused` on every attempt). curl does not retry refused connections
unless `--retry-connrefused` is set; the task script sets it, backs off, and falls back to the same path over FTP.
Re-running the task (another node) also works. The ENA metadata API can fail for a minute as well; the resolver
retries with back-off.

A network probe must test curl's exit status, not the output of a pipe (`curl ... | head -1 && echo OK` reports
OK when curl failed).

## Safety

- Never overwrite an existing verified FASTQ; re-download into a new folder and tell the analyst.
- Write only under `<project>/data/` and `<project>/workdir/`; never into another project.
- The download needs only public HTTPS; no credentials are used or stored.

## Agent Boundary

The agent resolves metadata, shows the sample list, fills in and submits the Slurm script, polls, and reports the
verified manifest. The analyst decides on the accession, the sample names and the target folder.

## Integration with Bio Orchestrator

Upstream: project conventions (plan, cluster-first). Downstream: `bulkRNAseq-prep-create-design-file-from-GEO`
(reads `<GSE>.geo_samples.tsv`), `bulkRNAseq-main-run-nf-core-rnaseq` (samplesheet from the verified manifest),
`bulkRNAseq-main-locate-input-data` (records the FASTQ location for the report), `bulkRNAseq-main-methods-summary`.

## Maintenance

Review when the ENA portal API fields or the GEO SOFT layout change, or when the sra-tools image tag is updated.
Maintainer: Stefan Boeing, PhD (stefan.boeing@crick.ac.uk), The Francis Crick Institute.
