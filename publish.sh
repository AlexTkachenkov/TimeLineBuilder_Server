#!/usr/bin/env bash
# WSL / Linux version of publish.ps1: rebuild the generated index pages,
# commit everything, and push.
#
#   ./publish.sh                         # auto commit message, push to GitHub
#   ./publish.sh "Add RecipeBook page"   # your own commit message
#   ./publish.sh "msg" --phones          # also push to the phone servers
#   ./publish.sh --dry-run               # rebuild + show what would be committed, no commit/push
#
# If ./publish.sh says "Permission denied", run:  bash publish.sh "msg"
set -euo pipefail

MESSAGE=""
PHONES=0
DRY_RUN=0
PHONE_REMOTES=(phone j8 J8_25052026)

for arg in "$@"; do
    case "$arg" in
        --phones)  PHONES=1 ;;
        --dry-run) DRY_RUN=1 ;;
        -h|--help) sed -n '2,10p' "$0"; exit 0 ;;
        -*)        echo "Unknown option: $arg" >&2; exit 1 ;;
        *)         MESSAGE="$arg" ;;
    esac
done

cd "$(dirname "$(readlink -f "$0")")"
export PYTHONIOENCODING=utf-8
PY=$(command -v python3 || command -v python) || { echo "python3 not found" >&2; exit 1; }

step() { printf '\n\033[36m== %s\033[0m\n' "$1"; }

step "Building home page cards"
"$PY" build_home.py

step "Building Archive index"
"$PY" Archive/01build_index.py

step "Staging changes"
git add -A
if git diff --cached --quiet; then
    printf '\n\033[33mNothing changed - nothing to commit or push.\033[0m\n'
    exit 0
fi
printf '\n\033[36mFiles in this commit:\033[0m\n'
git diff --cached --name-status | sed 's/^/  /'

if [ "$DRY_RUN" -eq 1 ]; then
    git reset --quiet
    printf '\n\033[33mDry run: changes unstaged, nothing committed or pushed.\033[0m\n'
    exit 0
fi

[ -n "$MESSAGE" ] || MESSAGE="Update site $(date '+%Y-%m-%d %H:%M')"
step "Committing: $MESSAGE"
git commit --quiet -m "$MESSAGE"

step "Pushing to GitHub (deploys GitHub Pages)"
git push origin main

if [ "$PHONES" -eq 1 ]; then
    for remote in "${PHONE_REMOTES[@]}"; do
        step "Pushing to $remote"
        git push "$remote" main || printf '  \033[33m%s unreachable - skipped\033[0m\n' "$remote"
    done
fi

printf '\n\033[32mDone. Deploy status: https://github.com/AlexTkachenkov/TimeLineBuilder_Server/actions\033[0m\n'
