#!/bin/bash
#SBATCH --job-name=RN19010_live_activity
#SBATCH --partition=ncpu
#SBATCH --cpus-per-task=8
#SBATCH --mem=8G
#SBATCH --time=00:45:00
#SBATCH --account=u_babs
#SBATCH --output=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/logs/%x.%j.out
# Live check of the Pathway_TF_Activity tab (skill bulkRNAseq-main-build-biologic-website, step 5; orchestration
# bulkRNAseq-programs-create-Pathway-TF-Activity-report step 14): link check of every page of the deployed activity book
# and an anonymous request (no credentials, no cookies) of the tab URLs, with a scan of the served pages for login /
# password / host strings. Run after biologic_deploy_RN19010.sh with BOOKS=04_pathway_tf_activity.
set -uo pipefail
export RN_REPO=AHR REPO=AHR
PROJECT=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010
IMAGE=/flask/apps/containers/all-singularity-images/r450.python310.ubuntu.22.04.v3.sif
REPOD=$PROJECT/scripts/AHR
BOOK=04_pathway_tf_activity
module purge; ml Singularity/3.6.4
PY="singularity exec --cleanenv --no-home -B /nemo -B /camp -B /flask $IMAGE /usr/bin/python3.10"
echo "== live $BOOK"
$PY $REPOD/claude_skills/bulkRNAseq-main-build-biologic-website/scripts/check_links.py live \
   --settings $REPOD/design/RN19010.analysis.settings.json --html $PROJECT/html_local/$BOOK --out $PROJECT/workdir/$BOOK --workers 16
rc=$?; echo "exit $rc"
mv $PROJECT/workdir/$BOOK/live_check.json $PROJECT/workdir/$BOOK/live_check_$BOOK.json 2>/dev/null || true
echo "== anonymous tab requests"
B=https://biologic.crick.ac.uk/mdata/RN19010/html
for P in Pathway_TF_Activity.html 02_progeny.htm 03_tf_activity.htm 04_activity_methods.htm 05_activity_downloads.htm Pathway_TF_Activity_notebook.htm; do
  code=$(curl -s -o "$PROJECT/workdir/tmp/live_$P" -w '%{http_code}' --max-time 60 "$B/$P")
  hits=$(grep -ciE 'password|passwd|db_host|db_user|db_port|mysql' "$PROJECT/workdir/tmp/live_$P" || true)
  echo "$code credential-pattern-lines=$hits $B/$P"
done
rm -f "$PROJECT"/workdir/tmp/live_*.htm* 2>/dev/null
exit $rc
