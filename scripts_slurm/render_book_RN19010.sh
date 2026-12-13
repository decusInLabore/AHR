#!/bin/bash
#SBATCH --job-name=RN19010_render
#SBATCH --partition=ncpu
#SBATCH --cpus-per-task=4
#SBATCH --mem=32G
#SBATCH --time=04:00:00
#SBATCH --output=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/logs/%x.%j.out
# Render the RN19010 Main_Analysis Quarto book inside the project image (skill bulkRNAseq-main-analysis-report-book).
# Quarto lives inside the image only; there is no quarto on the compute nodes.
set -euo pipefail
PROJECT=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010
IMAGE=/flask/apps/containers/all-singularity-images/r450.python310.ubuntu.22.04.v3.sif
BOOK=$PROJECT/scripts/AHR/analysis/01_main_analysis
LIB=$BOOK/renv/library/R-4.5/x86_64-pc-linux-gnu
QHOME=$PROJECT/workdir/quarto_home            # quarto and R need a writable HOME
mkdir -p "$QHOME" "$PROJECT/workdir/tmp"

module purge; ml Singularity/3.6.4
singularity exec --cleanenv -B /nemo -B /camp -B /flask \
    --env HOME="$QHOME",R_LIBS_USER="$LIB",XDG_CACHE_HOME="$QHOME/.cache",TMPDIR="$PROJECT/workdir/tmp",RN_PROJECT="$PROJECT",RN_REPO=AHR \
    "$IMAGE" bash -c "cd '$BOOK' && quarto render ${RENDER_ARGS:-}"
## second pass: the first pass records the figure/table counts per chapter (report_numbering.json); the
## second numbers continuously. PASSES=1 skips it.
if [ "${PASSES:-2}" = 2 ]; then
  rm -rf "$BOOK/_freeze"
  singularity exec --cleanenv -B /nemo -B /camp -B /flask \
    --env HOME="$QHOME",R_LIBS_USER="$LIB",XDG_CACHE_HOME="$QHOME/.cache",TMPDIR="$PROJECT/workdir/tmp",RN_PROJECT="$PROJECT",RN_REPO=AHR \
    "$IMAGE" bash -c "cd '$BOOK' && quarto render ${RENDER_ARGS:-}"
fi
echo "RENDER EXIT: $?"
ls -la "$PROJECT/html_local/01_main_analysis" | head -20
