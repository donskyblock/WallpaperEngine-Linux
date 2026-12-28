#!/usr/bin/env bash
# Checks a "Share a wallpaper" issue on this machine, the same way the GitHub workflow does.
#   tools/review-submission.sh 12         check issue 12 and print the result
#   tools/review-submission.sh 12 --add   also add it to the catalogue, ready to commit
# Needs the GitHub CLI (gh) and Python 3.
set -euo pipefail
[[ ${1:-} =~ ^[0-9]+$ && ( -z ${2:-} || ${2:-} == --add ) ]] || { sed -n '2,5s/^# //p' "$0" >&2; exit 2; }
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
gh api "repos/donskyblock/WallpaperEngine-Linux/issues/$1" --jq '{issue: .}' > "$work/event.json"
python3 -B tools/catalog.py submission "$work/event.json" "$work/out"
printf '\n%s\n' "$(cat "$work/out/comment.md")"
[[ ${2:-} == --add ]] || exit 0
[[ -f $work/out/entry.json ]] || { printf '\nNot added.\n' >&2; exit 1; }
id=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["id"])' "$work/out/entry.json")
cp "$work/out/entry.json" "catalog/community/$id.json"
python3 -B tools/catalog.py build
printf '\nAdded %s. To publish it:\n  git add catalog && git commit -m "catalogue: add %s (#%s)" && git push\n  gh issue close %s --comment "Published. Thank you!"\n' "$id" "$id" "$1" "$1"
