#!/bin/bash
#SBATCH --job-name=__PROJECT_ID___pathway
#SBATCH --partition=ncpu
#SBATCH --cpus-per-task=8
#SBATCH --mem=96G
#SBATCH --time=04:00:00
#SBATCH --output=%x.%j.out
# Pathway activation + reporter reads (skill bulkRNAseq-coverageplot-pathway-activation).
# STEP=reporter  eGFP (reporter) reads among the unmapped reads of every BAM -> workdir/<module>/transgene_reads.tsv
# STEP=pathway   target induction, pathway score, sort purity            -> workdir/<module>/pathway_*.tsv, sort_purity.tsv
# STEP=all       both, reporter first (default)
set -euo pipefail
STEP=${STEP:-all}
PROJECT=__PROJECT_DIR__
MOD=$PROJECT/scripts/__REPO__/analysis/__MODULE__
module purge; ml Singularity/3.6.4
cd "$MOD"
run() { singularity exec --cleanenv -B /nemo -B /camp -B /flask \
  --env R_LIBS_USER="$MOD/renv/library/R-4.5/x86_64-pc-linux-gnu",TMPDIR="$PROJECT/workdir/tmp",SLURM_CPUS_PER_TASK="$SLURM_CPUS_PER_TASK" \
  /flask/apps/containers/all-singularity-images/r450.python310.ubuntu.22.04.v3.sif \
  Rscript -e ".libPaths(c(Sys.getenv('R_LIBS_USER'), .Library)); source('$1')"; }
mkdir -p "$PROJECT/workdir/tmp"
if [ "$STEP" = reporter ] || [ "$STEP" = all ]; then run R/count_transgene_reads.R; fi
if [ "$STEP" = pathway ]  || [ "$STEP" = all ]; then
  singularity exec --cleanenv -B /nemo -B /camp -B /flask \
    --env R_LIBS_USER="$LIB",TMPDIR="$PROJECT/workdir/tmp" \
    "$IMAGE" Rscript -e ".libPaths(c(Sys.getenv('R_LIBS_USER'), .Library)); source('R/pathway_activation.R'); pa_run('.')"
fi
