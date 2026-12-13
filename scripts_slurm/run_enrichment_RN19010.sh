#!/bin/bash
#SBATCH --job-name=RN19010_enrich
#SBATCH --partition=ncpu
#SBATCH --cpus-per-task=8
#SBATCH --mem=32G
#SBATCH --time=03:00:00
#SBATCH --output=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/logs/%x.%j.out
# Hypergeometric + fGSEA against the project GMT (skill bulkRNAseq-main-category-enrichment).
set -euo pipefail
PROJECT=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010
IMAGE=/flask/apps/containers/all-singularity-images/r450.python310.ubuntu.22.04.v3.sif
LIB=$PROJECT/scripts/AHR/analysis/01_main_analysis/renv/library/R-4.5/x86_64-pc-linux-gnu
module purge; ml Singularity/3.6.4
singularity exec --cleanenv --no-home -B /nemo -B /camp -B /flask \
    --env RN_PROJECT="$PROJECT",RN_REPO=AHR,R_LIBS_USER="$LIB",SLURM_CPUS_PER_TASK="${SLURM_CPUS_PER_TASK:-8}" \
    "$IMAGE" Rscript "$PROJECT/scripts/AHR/scripts_slurm/enrichment_RN19010.R"
