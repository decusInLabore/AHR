#!/bin/bash
#SBATCH --job-name=RN19010_precheck
#SBATCH --partition=ncpu
#SBATCH --cpus-per-task=2
#SBATCH --mem=16G
#SBATCH --time=00:30:00
#SBATCH --output=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/logs/%x.%j.out
# Pre-upload link check of both books against the built viewer tables (skill bulkRNAseq-main-build-biologic-website, step 2).
set -uo pipefail
IMAGE=/flask/apps/containers/all-singularity-images/r450.python310.ubuntu.22.04.v3.sif
module purge; ml Singularity/3.6.4
for BOOK in 01_main_analysis 02_coverage_plots; do
  echo "== $BOOK"
  singularity exec --cleanenv --no-home -B /nemo -B /camp -B /flask "$IMAGE" /usr/bin/python3.10     /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/scripts/AHR/claude_skills/bulkRNAseq-main-build-biologic-website/scripts/check_links.py pre     --settings /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/scripts/AHR/design/RN19010.analysis.settings.json --html /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/html_local/$BOOK --tables /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/02_biologic_website
  echo "exit $?"; cp /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/02_biologic_website/precheck.json /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/02_biologic_website/precheck_$BOOK.json 2>/dev/null || true
done
