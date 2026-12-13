#!/bin/bash
#SBATCH --job-name=RN19010_deploy
#SBATCH --partition=ncpu
#SBATCH --cpus-per-task=2
#SBATCH --mem=8G
#SBATCH --time=00:30:00
#SBATCH --output=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/logs/%x.%j.out
# Publish the main book and the coverage book into the bioLOGIC web folder (skill bulkRNAseq-main-build-biologic-website, step 4).
set -uo pipefail
IMAGE=/flask/apps/containers/all-singularity-images/r450.python310.ubuntu.22.04.v3.sif
module purge; ml Singularity/3.6.4
for BOOK in ${BOOKS:-01_main_analysis 02_coverage_plots}; do
  echo "== deploy $BOOK"
  singularity exec --cleanenv --no-home -B /nemo -B /camp -B /flask "$IMAGE" /usr/bin/python3.10 \
    /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/scripts/AHR/claude_skills/bulkRNAseq-main-build-biologic-website/scripts/web_deploy.py \
    --settings /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/scripts/AHR/design/RN19010.analysis.settings.json --src /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/html_local/$BOOK
  echo "exit $?"
done
