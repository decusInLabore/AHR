#!/bin/bash
#SBATCH --job-name=RN19010_gmt
#SBATCH --partition=ncpu
#SBATCH --cpus-per-task=1
#SBATCH --mem=16G
#SBATCH --time=01:00:00
#SBATCH --output=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/logs/%x.%j.out
# Export the bioLOGIC categories into the cat_id-keyed project GMT (skill bulkRNAseq-main-category-enrichment).
set -euo pipefail
PROJECT=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010
IMAGE=/flask/apps/containers/all-singularity-images/r450.python310.ubuntu.22.04.v3.sif
LIB=$PROJECT/scripts/AHR/analysis/01_main_analysis/renv/library/R-4.5/x86_64-pc-linux-gnu
module purge; ml Singularity/3.6.4
singularity exec --cleanenv --no-home -B /nemo -B /camp -B /flask \
    --env RN_PROJECT="$PROJECT",RN_REPO=AHR,R_LIBS_USER="$LIB" \
    "$IMAGE" Rscript "$PROJECT/scripts/AHR/scripts_slurm/build_project_gmt_RN19010.R"
