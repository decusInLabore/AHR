#!/bin/bash
#SBATCH --job-name=RN19010_schema_check
#SBATCH --partition=ncpu
#SBATCH --cpus-per-task=1
#SBATCH --mem=4G
#SBATCH --time=00:15:00
#SBATCH --output=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/logs/%x.%j.out
# Read-only bioLOGIC lookup (website step 0 / category enrichment). No database writes.
set -euo pipefail
PROJECT=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010
IMAGE=/flask/apps/containers/all-singularity-images/r450.python310.ubuntu.22.04.v3.sif
LIB=$PROJECT/scripts/AHR/analysis/01_main_analysis/renv/library/R-4.5/x86_64-pc-linux-gnu
module purge; ml Singularity/3.6.4
singularity exec --cleanenv --no-home -B /nemo -B /camp -B /flask --env RN_PROJECT="$PROJECT",R_LIBS_USER="$LIB" \
  "$IMAGE" Rscript "$PROJECT/scripts/AHR/scripts_slurm/biologic_schema_check_RN19010.R"
