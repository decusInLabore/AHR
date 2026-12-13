#!/bin/bash
#SBATCH --job-name=RN19010_report
#SBATCH --partition=ncpu
#SBATCH --cpus-per-task=2
#SBATCH --mem=16G
#SBATCH --time=01:00:00
#SBATCH --output=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/logs/%x.%j.out
# Presentation copy to the web folder, then the Report text sections and the R-download check
# (skills bulkRNAseq-publish-powerpoint-presentation-on-biologic, bulkRNAseq-main-build-biologic-website).
set -uo pipefail
IMAGE=/flask/apps/containers/all-singularity-images/r450.python310.ubuntu.22.04.v3.sif
module purge; ml Singularity/3.6.4
echo "== publish presentation"
singularity exec --cleanenv --no-home -B /nemo -B /camp -B /flask "$IMAGE" /usr/bin/python3.10 \
  /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/scripts/AHR/claude_skills/bulkRNAseq-publish-powerpoint-presentation-on-biologic/scripts/publish_presentation.py \
  --settings /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/scripts/AHR/design/RN19010.analysis.settings.json --pptx /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/presentations/RN19010.result.summary.pptx
echo "exit $?"
for S in report_modules report_result_table report_presentation verify_r; do
  echo "== STEP $S"
  STEP=$S bash /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/scripts/AHR/scripts_slurm/run_biologic_website_RN19010.sh
done
