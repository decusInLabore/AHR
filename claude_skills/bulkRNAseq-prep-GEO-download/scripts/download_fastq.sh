#!/bin/bash
#SBATCH --job-name=geo_fastq
#SBATCH --partition=ncpu
#SBATCH --cpus-per-task=2
#SBATCH --mem=8G
#SBATCH --time=06:00:00
# download_fastq.sh - Slurm ARRAY job, one task per sample of a download manifest
# (skill bulkRNAseq-prep-GEO-download). Submit through scripts/run_geo_download.sh, not by hand:
#   sbatch --array=1-<n_samples>%<parallel> --export=ALL,MANIFEST=<...>,OUTDIR=<...> download_fastq.sh
# Per sample: every run file is fetched over HTTPS from ENA (resumable, retried), its md5 checked against the
# manifest, runs of the same sample concatenated per read (R1/R2) into <OUTDIR>/<sample_name>_R<n>.fastq.gz,
# reads counted and compared to the ENA read_count; result line in <OUTDIR>/.status/<sample_name>.tsv.
# Runs without an ENA fastq URL are dumped with fasterq-dump from the sra-tools container (SRA_IMAGE).
set -euo pipefail
: "${MANIFEST:?MANIFEST (the <GSE>.download_manifest.tsv) must be exported}"
: "${OUTDIR:?OUTDIR must be exported}"
SRA_IMAGE=${SRA_IMAGE:-docker://ncbi/sra-tools:3.1.1}
TASK=${SLURM_ARRAY_TASK_ID:?run as an array job}
mkdir -p "$OUTDIR/.status" "$OUTDIR/.tmp"

col() { awk -F'\t' -v c="$1" 'NR==1{for(i=1;i<=NF;i++) if($i==c) k=i; next} {print $k}' "$MANIFEST"; }
# n-th distinct sample_name of the manifest, in manifest order
SAMPLE=$(col sample_name | awk '!s[$0]++' | sed -n "${TASK}p")
[ -n "$SAMPLE" ] || { echo "no sample for task $TASK"; exit 1; }
echo "$(date '+%F %T') task $TASK sample $SAMPLE on $(hostname)"
TMP="$OUTDIR/.tmp/$SAMPLE"; mkdir -p "$TMP"
STATUS="$OUTDIR/.status/$SAMPLE.tsv"; rm -f "$STATUS"

# rows of this sample: SRR read url md5 read_count layout
ROWS="$TMP/rows.tsv"
paste <(col sample_name) <(col SRR) <(col read) <(col url) <(col md5) <(col read_count) <(col layout) \
  | awk -F'\t' -v s="$SAMPLE" '$1==s' | cut -f2- > "$ROWS"

fail=0
declare -A expected
while IFS=$'\t' read -r SRR READ URL MD5 RC LAYOUT; do
  f="$TMP/${SRR}_${READ}.fastq.gz"
  if [ -n "$URL" ]; then
    # ENA's HTTPS front end refuses connections intermittently: retry refused connections too, back off, and
    # fall back to the same path over FTP (ENA serves both) before giving up.
    ok=0
    for i in 1 2 3 4 5 6; do
      if curl -fsSL --retry 5 --retry-connrefused --retry-delay 20 -C - -o "$f" "$URL"; then ok=1; break; fi
      echo "https attempt $i failed"; sleep $(( 30 * i ))
    done
    if [ $ok -eq 0 ]; then
      FTPURL="ftp://${URL#*://}"
      for i in 1 2 3; do
        if curl -fsSL --retry 5 --retry-connrefused --retry-delay 20 -C - -o "$f" "$FTPURL"; then ok=1; break; fi
        echo "ftp attempt $i failed"; sleep 60
      done
    fi
    [ $ok -eq 1 ] || { echo "DOWNLOAD FAILED $SRR $READ"; fail=1; continue; }
    got=$(md5sum "$f" | cut -d' ' -f1)
    if [ "$got" != "$MD5" ]; then echo "MD5 MISMATCH $SRR $READ: $got vs $MD5"; fail=1; rm -f "$f"; continue; fi
    echo "md5 ok $SRR $READ"
  else
    echo "no ENA URL for $SRR - fasterq-dump fallback ($SRA_IMAGE)"
    ml Singularity/3.6.4 2>/dev/null || true
    singularity exec -B /nemo -B /camp "$SRA_IMAGE" fasterq-dump --split-files -e 2 -O "$TMP" "$SRR"
    gzip -f "$TMP/${SRR}"*.fastq
    if [ "$LAYOUT" = PAIRED ]; then mv "$TMP/${SRR}_${READ#R}.fastq.gz" "$f"; else mv "$TMP/${SRR}.fastq.gz" "$f"; fi
  fi
  expected[$READ]=$(( ${expected[$READ]:-0} + RC ))
done < "$ROWS"
if [ $fail -ne 0 ]; then printf "%s\tFAIL_MD5\n" "$SAMPLE" > "$STATUS"; exit 1; fi

# concatenate runs per read (gzip members concatenate losslessly), count reads, record
for READ in "${!expected[@]}"; do
  out="$OUTDIR/${SAMPLE}_${READ}.fastq.gz"
  cat $(ls "$TMP"/*_"${READ}".fastq.gz | sort) > "$out.part"
  mv "$out.part" "$out"
  n=$(( $(zcat "$out" | wc -l) / 4 ))
  md5=$(md5sum "$out" | cut -d' ' -f1)
  state=OK; [ "$n" -eq "${expected[$READ]}" ] || state=FAIL_READCOUNT
  printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\n" "$SAMPLE" "$READ" "$out" "$n" "${expected[$READ]}" "$md5" "$state" >> "$STATUS"
  echo "$SAMPLE $READ reads $n expected ${expected[$READ]} $state"
done
rm -rf "$TMP"
if grep -q FAIL "$STATUS"; then exit 1; fi
echo "$(date '+%F %T') done"
