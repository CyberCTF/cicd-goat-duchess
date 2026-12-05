#!/bin/bash
# CyberCTF addition (not in upstream). Upstream bakes one fixed PyPI token into the duchess
# repository's history (commit 43f216c adds `.pypirc`, commit 3259534 removes it). On CyberCTF the
# flag is issued per player and mounted by the launcher as a file, so before the repository is
# pushed to Gitea this script replaces the token in every commit that carries `.pypirc` with the
# player's one. Authors, dates and messages are kept; only the commit ids from the leak onwards
# change. With no flag file (an offline start: local, CI) the lab's inert development placeholder
# is written instead (kept in sync with .ctf/objectives.json `dev`), so upstream's own token is
# never the answer and never served.
set -euo pipefail

FLAG_FILE="${DUCHESS_FLAG_FILE:-/run/lab/duchess}"
REPO="${DUCHESS_REPO:-/setup/repositories/duchess}"
LEAK=43f216c2268a94ff03e5400cd4ca7a11243821b0   # upstream's ".": adds .pypirc with the token
MARK="$REPO/.git/cyberctf-flag-seeded"

# Development placeholder: a syntactically valid but inert PyPI token, never a real per-player value.
DEV_TOKEN='pypi-AgEIcHlwaS5vcmcCJGR1Y2hlc3MtZGV2LW9ubHktbm90LWEtcmVhbC1zZWNyZXQAAAACg'

if [ -e "$MARK" ]; then   # a restarted container: the history is already rewritten
  echo "flag: history already carries the token"
  exit 0
fi

if [ -s "$FLAG_FILE" ]; then
  TOKEN="$(tr -d '\r\n' < "$FLAG_FILE")"
  [ -n "$TOKEN" ] || { echo "flag: the mounted token is empty" >&2; exit 1; }
  WHAT="per-player token"
else
  TOKEN="$DEV_TOKEN"
  WHAT="development placeholder (no per-player token mounted)"
fi

cd "$REPO"
# The player's .pypirc: upstream's file with only the password value replaced. The token goes
# through the environment of awk (never a command line, never a sed pattern).
BLOB="$(git show "$LEAK:.pypirc" \
  | T="$TOKEN" awk '/^password = /{print "password = " ENVIRON["T"]; next} {print}' \
  | git hash-object -w --stdin)"
export BLOB

# Rewrite main from the leaking commit on: wherever .pypirc is tracked, point it at the new blob.
FILTER_BRANCH_SQUELCH_WARNING=1 git filter-branch -f --index-filter '
  if git ls-files --error-unmatch .pypirc >/dev/null 2>&1; then
    git update-index --cacheinfo 100644,"$BLOB",.pypirc
  fi' -- "$LEAK~1..main" >/dev/null

# Drop every trace of upstream's token from this copy, so only the new one exists here.
git symbolic-ref -d refs/remotes/origin/HEAD 2>/dev/null || true
git for-each-ref --format='%(refname)' refs/original refs/remotes | xargs -r -n1 git update-ref -d
git reflog expire --expire=now --all
git gc -q --prune=now
git reset -q --hard main

touch "$MARK"
echo "flag: $WHAT seeded into the duchess history ($(git rev-list --count main) commits)"
