#!/bin/bash
#SBATCH --job-name=RN19010_live
#SBATCH --partition=ncpu
#SBATCH --cpus-per-task=8
#SBATCH --mem=8G
#SBATCH --time=00:45:00
#SBATCH --output=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/logs/%x.%j.out
# Live check (skill bulkRNAseq-main-build-biologic-website, step 5), run with the image python (Crick CA certs).
set -uo pipefail
IMAGE=/flask/apps/containers/all-singularity-images/r450.python310.ubuntu.22.04.v3.sif
module purge; ml Singularity/3.6.4
PY="singularity exec --cleanenv --no-home -B /nemo -B /camp -B /flask $IMAGE /usr/bin/python3.10"
for BOOK in 01_main_analysis 02_coverage_plots; do
  echo "== live $BOOK"
  $PY /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/scripts/AHR/claude_skills/bulkRNAseq-main-build-biologic-website/scripts/check_links.py live \
     --settings /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/scripts/AHR/design/RN19010.analysis.settings.json --html /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/html_local/$BOOK --workers 16
  echo "exit $?"; cp /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/02_biologic_website/live_check.json /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/02_biologic_website/live_check_$BOOK.json 2>/dev/null || true
done
echo "== deliverable URLs"
for U in https://biologic.crick.ac.uk/mdata/RN19010/html/GitHub_Repo.html \
         https://biologic.crick.ac.uk/mdata/RN19010/html/Main_Analysis.html \
         https://biologic.crick.ac.uk/mdata/RN19010/html/Coverage_Plots.html \
         https://biologic.crick.ac.uk/mdata/RN19010/html/report_tables/RN19010.result.table.xlsx \
         https://biologic.crick.ac.uk/mdata/RN19010/report_presentations/RN19010.result.summary.pptx \
         https://biologic.crick.ac.uk/mdata/RN19010/report_presentations/RN19010.result.summary.pdf \
         https://biologic.crick.ac.uk/mdata/RN19010/slides/010_slide_10.jpg \
         https://biologic.crick.ac.uk/RN19010/report https://biologic.crick.ac.uk/RN19010/about; do
  echo "$(curl -s -o /dev/null -w '%{http_code}' --max-time 30 "$U") $U"
done
echo "== GitHub button target"; curl -s --max-time 30 https://biologic.crick.ac.uk/mdata/RN19010/html/GitHub_Repo.html
