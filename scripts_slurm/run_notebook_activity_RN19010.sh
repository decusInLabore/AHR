#!/bin/bash
#SBATCH --job-name=RN19010_notebook_activity
#SBATCH --partition=ncpu
#SBATCH --cpus-per-task=2
#SBATCH --mem=16G
#SBATCH --time=01:00:00
#SBATCH --account=u_babs
#SBATCH --output=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/logs/%x.%j.out
# Execute the mirrored rpy2 notebook of the 04_pathway_tf_activity book (skills bulkRNAseq-main-analysis-report-book,
# general-reproducible-analysis-environment) with the project venv kernel jupyter_venv_py310, and export it as the book
# page Pathway_TF_Activity_notebook.htm (.htm: not a bioLOGIC tab; no CDN script tags).
# The repository notebook is NOT modified: the executed copy goes to workdir/04_pathway_tf_activity/notebook/
# (the repository keeps the notebook without outputs). Run after the book render.
set -uo pipefail
export RN_REPO=AHR REPO=AHR
PROJECT=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010
IMAGE=/flask/apps/containers/all-singularity-images/r450.python310.ubuntu.22.04.v3.sif
BOOK=$PROJECT/scripts/AHR/analysis/04_pathway_tf_activity
LIB=$BOOK/renv/library/R-4.5/x86_64-pc-linux-gnu
VENV=$PROJECT/envs/jupyter_venv_py310
QHOME=$PROJECT/workdir/quarto_home
NBW=$PROJECT/workdir/04_pathway_tf_activity/notebook
OUT=$PROJECT/html_local/04_pathway_tf_activity
mkdir -p "$NBW" "$OUT" "$PROJECT/workdir/tmp"
module purge; ml Singularity/3.6.4
singularity exec --cleanenv --no-home -B /nemo -B /camp -B /flask \
  --env HOME="$QHOME",R_LIBS_USER="$LIB",TMPDIR="$PROJECT/workdir/tmp",XDG_CACHE_HOME="$QHOME/.cache",JUPYTER_DATA_DIR="$PROJECT/envs/jupyter_data",PROJECT_VENV="$VENV",RN_REPO=AHR,NB_WORK="$NBW",R_HOME=/usr/local/lib/R,LD_LIBRARY_PATH=/usr/local/lib/R/lib:/.singularity.d/libs,PATH="$VENV/bin:/usr/local/bin:/usr/bin:/bin" \
  "$IMAGE" bash -c "set -e; cd '$BOOK'
     jupyter nbconvert --to notebook --execute --ExecutePreprocessor.kernel_name=jupyter_venv_py310 \
       --ExecutePreprocessor.timeout=1800 --output Pathway_TF_Activity.executed --output-dir '$NBW' Pathway_TF_Activity.ipynb
     jupyter nbconvert --to html --embed-images --output Pathway_TF_Activity_notebook --output-dir '$NBW' \
       --HTMLExporter.require_js_url='' --HTMLExporter.mathjax_url='' '$NBW/Pathway_TF_Activity.executed.ipynb'"
rc=$?
echo "NOTEBOOK EXIT: $rc"
[ $rc -eq 0 ] || exit $rc
# strip the empty <script src=""> tags nbconvert leaves once the CDN urls are blanked; publish as .htm in the book
/usr/bin/python3 - "$NBW/Pathway_TF_Activity_notebook.html" "$OUT/Pathway_TF_Activity_notebook.htm" <<'PY'
import re, sys
t = open(sys.argv[1], encoding="utf-8").read()
pat = r'<script[^>]*\bsrc=""[^>]*>\s*</script>'
n = len(re.findall(pat, t)); open(sys.argv[2], "w", encoding="utf-8").write(re.sub(pat, "", t))
print(f"removed {n} empty script tags -> {sys.argv[2]}")
PY
grep -c 'REPRODUCED: notebook scores' "$OUT/Pathway_TF_Activity_notebook.htm"
cat "$NBW/notebook_reproduction_check.tsv" 2>/dev/null
ls -l "$OUT/Pathway_TF_Activity_notebook.htm"
