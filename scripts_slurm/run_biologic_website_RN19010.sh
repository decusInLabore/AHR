#!/bin/bash
#SBATCH --job-name=RN19010_biologic
#SBATCH --partition=ncpu
#SBATCH --cpus-per-task=4
#SBATCH --mem=48G
#SBATCH --time=03:00:00
#SBATCH --output=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/logs/%x.%j.out
# bioLOGIC website of RN19010 (skill bulkRNAseq-main-build-biologic-website).
# STEP=build | result_table | upload | replace | report_result_table | report_modules | report_presentation | report_amendment | verify_r
# PROJECT_ID, REPO and BOOK must reach the container: the driver reads them with Sys.getenv().
set -euo pipefail
PROJECT=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010
IMAGE=/flask/apps/containers/all-singularity-images/r450.python310.ubuntu.22.04.v3.sif
LIB=$PROJECT/scripts/AHR/analysis/01_main_analysis/renv/library/R-4.5/x86_64-pc-linux-gnu
mkdir -p "$PROJECT/workdir/02_biologic_website" "$PROJECT/workdir/tmp" "$PROJECT/workdir/logs"
module purge; ml Singularity/3.6.4
singularity exec --cleanenv --no-home -B /nemo -B /camp -B /flask \
  --env RN_PROJECT="$PROJECT",R_LIBS_USER="$LIB",PROJECT_ID=RN19010,REPO=AHR,BOOK="${BOOK:-01_main_analysis}",STEP="${STEP:-build}",TABLES="${TABLES:-main}",TMPDIR="$PROJECT/workdir/tmp" \
  "$IMAGE" Rscript "$PROJECT/scripts/AHR/scripts_slurm/biologic_website_RN19010.R"
echo "STEP ${STEP:-build} EXIT: $?"
