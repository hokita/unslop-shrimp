#!/bin/sh
set -eu

REPO="$(CDPATH= cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

fail() { echo "FAIL: $1"; exit 1; }

CLONE="$WORK/clone"
mkdir "$CLONE"
cp -R "$REPO/skills" "$REPO/scripts" "$REPO/claude-md-snippet.md" "$CLONE/"
cd "$CLONE"
sh scripts/build.sh >/dev/null
git init -q
git add -A
commit() { git -c user.name=test -c user.email=test@example.invalid commit -qm "$1"; }
commit base

sh scripts/check-built.sh >/dev/null 2>&1 || fail "check-built.sh failed on a clean tree"

echo "changed" >> skills/unslop-code/SKILL.md
git add -A
commit stale
if sh scripts/check-built.sh >/dev/null 2>&1; then
  fail "check-built.sh passed a stale manifest.json"
fi
git reset -q --hard HEAD~1

git rm -q --cached manifest.json
commit untracked
if sh scripts/check-built.sh >/dev/null 2>&1; then
  fail "check-built.sh passed an untracked manifest.json"
fi

echo "PASS check-built.test.sh"
