#!/bin/bash
#SBATCH --job-name=RN19010_cov_render
#SBATCH --partition=ncpu
#SBATCH --cpus-per-task=4
#SBATCH --mem=48G
#SBATCH --time=03:00:00
#SBATCH --output=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/logs/%x.%j.out
# Render the RN19010 coverage book (analysis/02_coverage_plots) to html_local/02_coverage_plots inside the project
# image (skills bulkRNAseq-coverageplot-plotting, bulkRNAseq-main-analysis-report-book). Reads only the precomputed
# outputs of workdir/02_coverage_plots (run_coverage_preprocessing_RN19010.sh, run_pathway_activation_RN19010.sh).
# Two passes: the first records the figure/table counts per chapter (report_numbering.json), the second numbers
# continuously across the book. PASSES=1 skips the second pass.
set -euo pipefail
PROJECT=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010
IMAGE=/flask/apps/containers/all-singularity-images/r450.python310.ubuntu.22.04.v3.sif
BOOK=$PROJECT/scripts/AHR/analysis/02_coverage_plots
LIB=$BOOK/renv/library/R-4.5/x86_64-pc-linux-gnu
QHOME=$PROJECT/workdir/quarto_home            # quarto and R need a writable HOME
mkdir -p "$QHOME" "$PROJECT/workdir/tmp" "$PROJECT/workdir/logs"

module purge; ml Singularity/3.6.4
render() {
  singularity exec --cleanenv --no-home -B /nemo -B /camp -B /flask \
    --env HOME="$QHOME",R_LIBS_USER="$LIB",XDG_CACHE_HOME="$QHOME/.cache",TMPDIR="$PROJECT/workdir/tmp",RN_PROJECT="$PROJECT",RN_REPO=AHR \
    "$IMAGE" bash -c "cd '$BOOK' && quarto render ${RENDER_ARGS:-}"
}
rm -rf "$BOOK/_freeze"
echo "== pass 1 $(date)"; render
if [ "${PASSES:-2}" = 2 ]; then
  rm -rf "$BOOK/_freeze"
  echo "== pass 2 $(date)"; render
fi
cat "$BOOK/report_numbering.json"
## rendering can rewrite the colour sheet's quoting; the sheet is a project record - restore it
cd "$PROJECT/scripts/AHR" && { git checkout -- design/sample.name.and.group.colors.csv || echo "WARN: colour sheet not restored - run git checkout on the login node"; }
echo "RENDER EXIT: 0"
ls -la "$PROJECT/html_local/02_coverage_plots" | head -20
