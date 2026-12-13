#!/usr/bin/env bash
# run_geo_download.sh - submit the FASTQ download of a resolved GEO series to Slurm
# (skill bulkRNAseq-prep-GEO-download). Runs ON THE LOGIN NODE; from the Claude Science sandbox:
#   ssh -o BatchMode=yes <user>@<login node> \
#     "GSE=... OUTDIR=... SKILL_SCRIPTS=... LOGDIR=... bash <SKILL_SCRIPTS>/run_geo_download.sh"
# Submits, chained by dependencies:
#   1. a short network probe (ENA reachable from a compute node?),
#   2. the array download job (one task per sample, at most PARALLEL at once),
#   3. the verification job (writes <GSE>.download_manifest.verified.tsv).
set -euo pipefail
GSE=${GSE:?e.g. GSE140292}
OUTDIR=${OUTDIR:?<project>/data/fastq}
SKILL_SCRIPTS=${SKILL_SCRIPTS:?<repo>/claude_skills/bulkRNAseq-prep-GEO-download/scripts}
LOGDIR=${LOGDIR:?<project>/workdir/geo_download/logs}
ACCOUNT=${ACCOUNT:-u_babs}
PARALLEL=${PARALLEL:-8}
TASKS=${TASKS:-}            # e.g. TASKS=3,7 re-runs only those array tasks (no probe)
MANIFEST="$OUTDIR/$GSE.download_manifest.tsv"
[ -s "$MANIFEST" ] || { echo "missing $MANIFEST - run geo_resolve.py first"; exit 2; }
mkdir -p "$LOGDIR"
ucol() { awk -F'\t' -v c="$1" 'NR==1{for(i=1;i<=NF;i++) if($i==c) k=i; next} {print $k}' "$MANIFEST"; }
N=$(ucol sample_name | awk '!s[$0]++' | wc -l)
URL=$(ucol url | grep -m1 .)
probe=$(sbatch --parsable -A "$ACCOUNT" -p ncpu -c 1 --mem=1G -t 00:05:00 -J "${GSE}_netprobe" \
  -o "$LOGDIR/%x.%j.out" --wrap "curl -sSfI --retry 3 --retry-connrefused --max-time 60 -o /dev/null '$URL' && echo PROBE_OK")
ARRAY=${TASKS:-1-$N}
arr=$(sbatch --parsable -A "$ACCOUNT" --dependency=afterok:"$probe" --array="$ARRAY"%"$PARALLEL" -J "${GSE}_fastq" \
  -o "$LOGDIR/%x.%A_%a.out" --export=ALL,MANIFEST="$MANIFEST",OUTDIR="$OUTDIR" "$SKILL_SCRIPTS/download_fastq.sh")
ver=$(sbatch --parsable -A "$ACCOUNT" -p ncpu -c 1 --mem=2G -t 00:10:00 --dependency=afterok:"$arr" \
  -J "${GSE}_verify" -o "$LOGDIR/%x.%j.out" \
  --wrap "python3 '$SKILL_SCRIPTS/verify_downloads.py' '$MANIFEST' '$OUTDIR'")
echo "probe $probe  array $arr ($ARRAY%$PARALLEL)  verify $ver"
