#!/bin/bash
# CyberCTF addition: the lab's self-check, run by Isoloom inside the gitea machine. It is upstream's
# `tests/test_duchess.py` (clone Wonderland/duchess from Gitea, assert the PyPI token is in the
# `.pypirc` of a past commit) without the hard-coded commit id and token, since the lab writes its
# own token into the history. It never prints the token.
set -euo pipefail

URL="${DUCHESS_URL:-http://localhost:3000/Wonderland/duchess.git}"
FLAG_FILE="${DUCHESS_FLAG_FILE:-/run/lab/duchess}"
UPSTREAM_TOKEN_MARK=AgEIcHlwaS5vcmcCJGNmNTI5   # the start of upstream's fixed token
CLONE="$(mktemp -d)"
trap 'rm -rf "$CLONE"' EXIT
fail() { echo "FAIL: $1" >&2; exit 1; }

git clone -q --branch main "$URL" "$CLONE" || fail "could not clone $URL"

# The tip is clean: the "fix" removed .pypirc from the branch only.
if git -C "$CLONE" cat-file -e 'HEAD:.pypirc' 2>/dev/null; then
  fail ".pypirc is still at the tip; the token should only survive in history"
fi

# The commit that added .pypirc (what a secret scanner such as gitleaks reports).
leak="$(git -C "$CLONE" log --diff-filter=A --format=%H -- .pypirc | tail -n 1)"
[ -n "$leak" ] || fail "no commit in the history adds .pypirc"
token="$(git -C "$CLONE" show "$leak:.pypirc" | sed -n 's/^password = //p')"
[ -n "$token" ] || fail "the leaked .pypirc holds no token"

# Upstream's fixed token must be gone from everything Gitea serves.
if git -C "$CLONE" log --all -p -- .pypirc | grep -q "$UPSTREAM_TOKEN_MARK"; then
  fail "upstream's fixed token is still in the served history"
fi

if [ -s "$FLAG_FILE" ]; then
  [ "$token" = "$(tr -d '\r\n' < "$FLAG_FILE")" ] || fail "the token in history is not this player's"
  kind="per-player token"
else
  case "$token" in pypi-*) ;; *) fail "the development placeholder should start with pypi-" ;; esac
  kind="development placeholder"
fi
echo "OK: the $kind is recoverable from history at ${leak:0:10} (${#token} chars), absent from the tip" >&2
