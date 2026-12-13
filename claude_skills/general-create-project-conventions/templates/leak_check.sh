#!/usr/bin/env bash
## leak_check.sh - run from the repository root before EVERY push (skill general-create-project-conventions).
## Scans tracked + staged files, untracked-but-not-ignored files, the full git history, and office / image files for
## (a) the identifiers in leak_check_pattern and (b) the literal connection values of the git-ignored
## config/local_connection.json. Prints file names and hit COUNTS only - never the matching text, so the log itself
## cannot leak. Exit 0 = clean; exit 1 = hits to review; exit 2 = config problem. Copy to scripts_slurm/ or run as is.
set -uo pipefail
CFG=config/local_connection.json
[ -f "$CFG" ] || { echo "FAIL: $CFG missing (copy config/local_connection.example.json and fill it in)"; exit 2; }
git check-ignore -q "$CFG" || { echo "FAIL: $CFG is not git-ignored"; exit 2; }
if git ls-files --error-unmatch "$CFG" >/dev/null 2>&1; then echo "FAIL: $CFG is tracked"; exit 2; fi
if git log --all --format=%H -- "$CFG" | grep -q .; then echo "FAIL: $CFG appears in the history"; exit 2; fi

PAT=$(python3 - <<'P'
import json, re
c = json.load(open("config/local_connection.json"))
parts = [c.get("leak_check_pattern", "")]
## db_user / nemo_user are left out on purpose: a username is usually part of the canonical project path, so it
## would hit every path. Put user names that must never appear (other people, DB accounts) into leak_check_pattern.
for k in ("db_host", "pwd_file", "nemo_login", "libreoffice_sif_source"):
    v = str(c.get(k) or "").strip()
    if v and not v.startswith("<"):
        parts.append(re.sub(r'([.\[\](){}*+?|^$\\])', r'\\\1', v))
port = str(c.get("db_port") or "").strip()
if port.isdigit():
    parts.append(r"(port[^0-9]{0,6}|:)" + port + r"([^0-9]|$)")
print("|".join(p for p in parts if p))
P
)
[ -n "$PAT" ] || { echo "FAIL: empty leak pattern"; exit 2; }
EXCL=(':!config/local_connection.example.json')
hits=0
report() { if [ -n "$1" ]; then echo "$1"; hits=1; fi; }

echo "== 1 tracked and staged files (index)"
report "$(git grep --cached -c -I -i -E "$PAT" -- . "${EXCL[@]}" 2>/dev/null)"

echo "== 2 untracked files that are not ignored"
report "$(git ls-files -o --exclude-standard -z | xargs -0 -r grep -c -I -i -E "$PAT" 2>/dev/null | grep -v ':0$')"

echo "== 3 full history (every commit, every branch)"
report "$(git rev-list --all | xargs -r -n 50 git grep -c -I -i -E "$PAT" 2>/dev/null | grep -v 'local_connection.example.json' | sort -u)"
n=$(git log --all --format='%H %s%n%b' | grep -c -i -E "$PAT")
[ "${n:-0}" -gt 0 ] && report "   commit messages with hits: $n"

echo "== 4 office files and text-bearing images (pptx/docx/xlsx/svg/pdf/png/jpg metadata)"
scan_office() { git ls-files -z '*.pptx' '*.docx' '*.xlsx' | while IFS= read -r -d '' f; do
  n=$(unzip -p "$f" 2>/dev/null | grep -a -c -i -E "$PAT"); [ "${n:-0}" -gt 0 ] && echo "$f:$n"; done; }
scan_binary() { git ls-files -z '*.svg' '*.pdf' '*.png' '*.jpg' '*.jpeg' | while IFS= read -r -d '' f; do
  n=$(strings "$f" | grep -c -i -E "$PAT"); [ "${n:-0}" -gt 0 ] && echo "$f:$n"; done; }
report "$(scan_office)"
report "$(scan_binary)"
echo "   images to LOOK AT by eye (rendered content is not text-searchable):"
git ls-files '*.png' '*.jpg' '*.jpeg' '*.svg' '*.pdf' '*.gif' | sed 's/^/   /'

echo "== 5 absolute paths (review: only this project folder or generic institute infrastructure)"
git grep --cached -h -o -I -E '/(nemo|camp|flask)/[A-Za-z0-9_./-]+' -- . | sed -E 's#^((/[^/]+){1,6}).*#\1#' | sort | uniq -c | sort -rn | head -40

if [ "$hits" -eq 0 ]; then echo "LEAK CHECK: CLEAN"; exit 0; else echo "LEAK CHECK: HITS - review the files above before pushing"; exit 1; fi
