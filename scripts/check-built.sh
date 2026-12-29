#!/bin/sh
set -eu

ROOT="$(CDPATH= cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

sh scripts/build.sh
status="$(git status --porcelain -- manifest.json INSTALL.md)"
[ -z "$status" ] && exit 0
echo "manifest.json or INSTALL.md does not match the sources or is not committed:" >&2
echo "$status" >&2
git --no-pager diff -- manifest.json INSTALL.md >&2
exit 1
