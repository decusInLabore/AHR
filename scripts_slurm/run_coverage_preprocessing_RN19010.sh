#!/bin/bash
#SBATCH --job-name=RN19010_cov_pre
#SBATCH --partition=ncpu
#SBATCH --cpus-per-task=16
#SBATCH --mem=64G
#SBATCH --time=02:00:00
#SBATCH --output=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/logs/%x.%j.out
# Coverage preprocessing for analysis/02_coverage_plots (skill bulkRNAseq-coverageplot-preprocessing). [GENE ...] optional.
set -euo pipefail
PROJECT=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010
IMAGE=/flask/apps/containers/all-singularity-images/r450.python310.ubuntu.22.04.v3.sif
MOD=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/scripts/AHR/analysis/02_coverage_plots
LIB=$MOD/renv/library/R-4.5/x86_64-pc-linux-gnu
module purge; ml Singularity/3.6.4
mkdir -p "$PROJECT/workdir/tmp"; cd "$MOD"
singularity exec --cleanenv -B /nemo -B /camp -B /flask \
  --env R_LIBS_USER="$LIB",TMPDIR="$PROJECT/workdir/tmp",SLURM_CPUS_PER_TASK="$SLURM_CPUS_PER_TASK" \
  "$IMAGE" Rscript -e '.libPaths(c(Sys.getenv("R_LIBS_USER"), .Library)); source("R/run_coverage_preprocessing.R")' "$@"
