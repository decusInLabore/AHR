#!/bin/bash
#SBATCH --job-name=RN19010_check_activity
#SBATCH --partition=ncpu
#SBATCH --cpus-per-task=1
#SBATCH --mem=4G
#SBATCH --time=00:20:00
#SBATCH --account=u_babs
#SBATCH --output=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/logs/%x.%j.out
# Post-render check of the 04_pathway_tf_activity book (skill general-html-report-style, check_report.py) with the
# image's python 3.10; JSON to workdir/04_pathway_tf_activity/check_report.json (gate of the OmniPath cleanup step).
set -uo pipefail
export RN_REPO=AHR REPO=AHR
PROJECT=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010
IMAGE=/flask/apps/containers/all-singularity-images/r450.python310.ubuntu.22.04.v3.sif
REPOD=$PROJECT/scripts/AHR
CR=$REPOD/claude_skills/general-html-report-style/style/check_report.py
BOOK=$REPOD/analysis/04_pathway_tf_activity
module purge; ml Singularity/3.6.4
singularity exec --cleanenv --no-home -B /nemo -B /camp -B /flask "$IMAGE" /usr/bin/python3.10 "$CR" \
  "$PROJECT/html_local/04_pathway_tf_activity" --main Pathway_TF_Activity.html --quarto "$BOOK/_quarto.yml" \
  --json "$PROJECT/workdir/04_pathway_tf_activity/check_report.json"
rc=$?
echo "CHECK EXIT: $rc"; exit $rc
