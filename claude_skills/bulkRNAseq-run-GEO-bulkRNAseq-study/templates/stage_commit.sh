#!/usr/bin/env bash
## stage_commit.sh - end-of-stage documentation for a GEO bulk RNA-seq study
## (skill bulkRNAseq-run-GEO-bulkRNAseq-study). Run from the repository root:
##   STAGE=S4 STATUS=done SUMMARY="main analysis book rendered, check PASS" JOBS="123,124" \
##   OUTPUTS="html_local/01_main_analysis" NOTE="" PROJECT_ID=<id> bash scripts_slurm/stage_commit_<id>.sh
## Steps: restore the colour sheet, ledger row, forbidden-path guard, leak check (reviewed hits from
## config/leak_check_reviewed.tsv are accepted only with an identical hit count), commit, push.
## Prints file names and counts only. Exit 0 = pushed; 1 = stopped (reason printed).
set -uo pipefail
: "${STAGE:?STAGE=S0..S10}"; : "${SUMMARY:?SUMMARY=one line}"; : "${PROJECT_ID:?PROJECT_ID=<id>}"
STATUS=${STATUS:-done}; JOBS=${JOBS:-}; OUTPUTS=${OUTPUTS:-}; NOTE=${NOTE:-}; PUSH=${PUSH:-1}
LEDGER=design/${PROJECT_ID}.study_progress.tsv
LEAK=claude_skills/general-create-project-conventions/templates/leak_check.sh
REVIEWED=config/leak_check_reviewed.tsv
[ -d .git ] || { echo "STOP: run from the repository root"; exit 1; }
[ -f "$LEAK" ] || { echo "STOP: $LEAK missing"; exit 1; }

# 1 renders may rewrite the quoting of the colour sheet
git ls-files --error-unmatch design/sample.name.and.group.colors.csv >/dev/null 2>&1 && \
  git checkout -- design/sample.name.and.group.colors.csv

# 2 ledger row (commit column filled after the commit)
[ -f "$LEDGER" ] || printf 'stage\tstatus\tdate\tslurm_jobs\toutputs\tcommit\tnote\n' > "$LEDGER"
printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$STAGE" "$STATUS" "$(date +%F)" "$JOBS" "$OUTPUTS" "pending" "$NOTE" >> "$LEDGER"

# 3 stage everything, then refuse forbidden paths
git add -A
BAD=$(git diff --cached --name-only | grep -E '(^|/)config/local_connection\.json$|\.bundle$|(^|/)private/|\.(html?|bam|bai|fastq|fq|gz|rds|pptx)$|(^|/)(_freeze|_book|\.quarto|renv/library)/' \
      | grep -vE '^claude_skills/.*/(templates|reference)/.*\.html$')
if [ -n "$BAD" ]; then echo "STOP: forbidden files staged:"; echo "$BAD"; git reset -q; exit 1; fi
NB=$(git diff --cached --name-only | grep '\.ipynb$' | while read -r f; do
  python3 -c "import json,sys;nb=json.load(open(sys.argv[1]));print(sys.argv[1]) if any(c.get('outputs') for c in nb['cells']) else None" "$f"; done)
[ -n "$NB" ] && { echo "STOP: notebooks with outputs:"; echo "$NB"; git reset -q; exit 1; }

# 4 leak check; accept only reviewed file:count pairs
OUT=$(bash "$LEAK" 2>&1); RC=$?
[ $RC -eq 2 ] && { echo "$OUT" | tail -3; echo "STOP: leak-check configuration problem"; git reset -q; exit 1; }
if [ $RC -ne 0 ]; then
  HITS=$(echo "$OUT" | sed -n '/^== 1/,/images to LOOK/p' | grep -vE '^==|images to LOOK' | sed -E 's/^[0-9a-f]{40}://' | sort -u)
  OPEN=$(echo "$HITS" | while IFS= read -r h; do [ -z "$h" ] && continue
    f=${h%:*}; n=${h##*:}
    if [ -f "$REVIEWED" ] && awk -F'\t' -v f="$f" -v n="$n" 'NR>1 && $1==f && $2==n {ok=1} END{exit !ok}' "$REVIEWED"; then :; else echo "$h"; fi
  done)
  if [ -n "$OPEN" ]; then
    echo "STOP: leak-check hits not in $REVIEWED (file:count) - review, fix or record with a reason:"; echo "$OPEN"
    git reset -q; exit 1
  fi
  echo "leak check: only reviewed hits ($(echo "$HITS" | grep -c .) file:count pairs)"
else echo "leak check: CLEAN"; fi

# 5 commit, fill the commit id into the ledger, amend, push
git commit -q -m "[${PROJECT_ID}][${STAGE}] ${SUMMARY}" || { echo "STOP: nothing to commit"; exit 1; }
SHA=$(git rev-parse --short HEAD)
python3 - "$LEDGER" "$SHA" <<'P'
import sys; p, sha = sys.argv[1:]
L = open(p).read().splitlines(); r = L[-1].split("\t")
if r[5] == "pending": r[5] = sha; L[-1] = "\t".join(r)
open(p, "w").write("\n".join(L) + "\n")
P
git add "$LEDGER"; git commit -q --amend --no-edit
echo "committed $(git rev-parse --short HEAD): [${PROJECT_ID}][${STAGE}] ${SUMMARY}"
if [ "$PUSH" = "1" ]; then
  git push -q origin HEAD 2>&1 | tail -2; [ "${PIPESTATUS[0]}" -eq 0 ] || { echo "STOP: push failed - report, do not force"; exit 1; }
  echo "pushed to $(git remote get-url origin | sed -E 's#^(git@|https://)##')"
fi
