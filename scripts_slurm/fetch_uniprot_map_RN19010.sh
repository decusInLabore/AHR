#!/bin/bash
#SBATCH --job-name=RN19010_uniprot_map
#SBATCH --partition=ncpu
#SBATCH --cpus-per-task=1
#SBATCH --mem=4G
#SBATCH --time=00:30:00
#SBATCH --account=u_babs
#SBATCH --output=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/logs/%x.%j.out
# RN19010 project runner (generated from claude_skills/bulkRNAseq-programs-CollecTRI-DoRothEA/scripts/run_fetch_uniprot_map.sh).
# Slurm template (skill bulkRNAseq-programs-CollecTRI-DoRothEA). Fetch ONCE the Ensembl UniProt cross-reference
# table of the SAME Ensembl release / assembly as the counts annotation, used to translate the UniProt accessions
# that the OmnipathR human->mouse orthology translation leaves in CollecTRI / DoRothEA (sources and targets) into
# gene symbols. Writes <workdir>/<book>/resources/ensembl_<release>_<organism>_uniprot.tsv.gz + a provenance
# JSON (URL, date, md5, Slurm job, size). Skips the download if the file exists (FORCE=1 re-fetches).
# Needs internet on the compute node. No sandbox / login-node fallback: if this fails, ask the analyst.
set -euo pipefail
export RN_REPO=AHR REPO=AHR
PROJECT=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010
BOOK=04_pathway_tf_activity
REL=${ENSEMBL_RELEASE:-116}            # e.g. 105 (= the counts annotation)
SPECIES=${ENSEMBL_SPECIES:-mus_musculus}        # e.g. mus_musculus
PREFIX=${ENSEMBL_PREFIX:-Mus_musculus.GRCm39}           # e.g. Mus_musculus.GRCm39
ORG=${ORGANISM:-mouse}                          # e.g. mouse
RES=$PROJECT/workdir/$BOOK/resources
OUT=$RES/ensembl_${REL}_${ORG}_uniprot.tsv.gz
URL=https://ftp.ensembl.org/pub/release-${REL}/tsv/${SPECIES}/${PREFIX}.${REL}.uniprot.tsv.gz
mkdir -p "$RES"
if [[ -s "$OUT" && "${FORCE:-0}" != "1" ]]; then
  echo "cached: $OUT (FORCE=1 to re-fetch)"
else
  curl -fsSL --retry 3 -o "$OUT.part" "$URL"
  gzip -t "$OUT.part"
  mv "$OUT.part" "$OUT"
fi
MD5=$(md5sum "$OUT" | cut -d' ' -f1)
NROW=$(zcat "$OUT" | wc -l)
cat > "$RES/ensembl_uniprot_provenance.json" <<JSON
{
  "file": "$(basename "$OUT")",
  "url": "$URL",
  "ensembl_release": "$REL",
  "organism": "$ORG",
  "fetched_or_checked_at": "$(date -Iseconds)",
  "slurm_job": "${SLURM_JOB_ID:-NA}",
  "md5": "$MD5",
  "n_lines": $NROW,
  "purpose": "translate UniProt accessions left by the OmnipathR orthology translation in CollecTRI / DoRothEA into gene symbols of the same Ensembl release as the counts"
}
JSON
echo "UNIPROT MAP OK: $OUT md5 $MD5 lines $NROW"
