#!/bin/bash
#SBATCH --job-name=RN19010_render_progeny
#SBATCH --partition=ncpu
#SBATCH --cpus-per-task=4
#SBATCH --mem=32G
#SBATCH --time=01:00:00
#SBATCH --account=u_babs
#SBATCH --output=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/logs/%x.%j.out
# RN19010 project runner (generated from claude_skills/bulkRNAseq-programs-PROGENy-signaling/scripts/run_render_chapter.sh).
# Test-render ONE chapter of the pathway / TF activity book (default 02_progeny.qmd) into html_local/<book>/.
# The full book render (numbering across chapters, notebook) is the book step's job, not this one.
# Never run two renders of the same book at once (shared numbering registry report_numbering.json).
set -euo pipefail
export RN_REPO=AHR REPO=AHR
PROJECT=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010
IMAGE=/flask/apps/containers/all-singularity-images/r450.python310.ubuntu.22.04.v3.sif
BOOK=$PROJECT/scripts/AHR/analysis/04_pathway_tf_activity
LIB=$BOOK/renv/library/R-4.5/x86_64-pc-linux-gnu
QHOME=$PROJECT/workdir/quarto_home
CH=${CHAPTER:-02_progeny.qmd}
mkdir -p "$QHOME" "$PROJECT/workdir/tmp"
module purge; ml Singularity/3.6.4
singularity exec --cleanenv --no-home -B /nemo -B /camp -B /flask \
  --env HOME="$QHOME",R_LIBS_USER="$LIB",XDG_CACHE_HOME="$QHOME/.cache",TMPDIR="$PROJECT/workdir/tmp",RN_PROJECT="$PROJECT",RN_REPO=AHR \
  "$IMAGE" bash -c "set -e; cd '$BOOK'; quarto render '$CH'"
echo "RENDER EXIT: $?"
