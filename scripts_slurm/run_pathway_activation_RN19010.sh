#!/bin/bash
#SBATCH --job-name=RN19010_pathway
#SBATCH --partition=ncpu
#SBATCH --cpus-per-task=8
#SBATCH --mem=96G
#SBATCH --time=04:00:00
#SBATCH --output=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/logs/%x.%j.out
# eGFP-KASH reporter reads among unmapped reads, then AhR pathway activation tables
# (skill bulkRNAseq-coverageplot-pathway-activation). STEP=reporter|pathway|all (default all).
set -euo pipefail
PROJECT=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010
IMAGE=/flask/apps/containers/all-singularity-images/r450.python310.ubuntu.22.04.v3.sif
MOD=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/scripts/AHR/analysis/02_coverage_plots
LIB=$MOD/renv/library/R-4.5/x86_64-pc-linux-gnu
module purge; ml Singularity/3.6.4
mkdir -p "$PROJECT/workdir/tmp"; cd "$MOD"
STEP=${STEP:-all}
run() { singularity exec --cleanenv -B /nemo -B /camp -B /flask \
  --env R_LIBS_USER="$LIB",TMPDIR="$PROJECT/workdir/tmp",SLURM_CPUS_PER_TASK="$SLURM_CPUS_PER_TASK" \
  "$IMAGE" Rscript -e ".libPaths(c(Sys.getenv('R_LIBS_USER'), .Library)); source('$1')"; }
if [ "$STEP" = reporter ] || [ "$STEP" = all ]; then run R/count_transgene_reads.R; fi
if [ "$STEP" = pathway ]  || [ "$STEP" = all ]; then
  singularity exec --cleanenv -B /nemo -B /camp -B /flask \
    --env R_LIBS_USER="$LIB",TMPDIR="$PROJECT/workdir/tmp" \
    "$IMAGE" Rscript -e ".libPaths(c(Sys.getenv('R_LIBS_USER'), .Library)); source('R/pathway_activation.R'); pa_run('.')"
fi
