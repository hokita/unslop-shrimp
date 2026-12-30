#!/bin/sh
set -eu

REPO="$(CDPATH= cd "$(dirname "$0")/.." && pwd)"

fail() { echo "FAIL: $1"; exit 1; }

job_block() {
  awk -v job="  $1:" '
    $0 == job { inside = 1; next }
    inside && /^  [^ ]/ { exit }
    inside { print }' "$REPO/.github/workflows/check.yml"
}

TRIGGERS="$(awk '$0 == "on:" { inside = 1; next } inside && /^[^ ]/ { exit } inside { print }' "$REPO/.github/workflows/check.yml")"
[ "$TRIGGERS" = "$(printf '  push:\n    branches: [main]')" ] || fail "check.yml must run only on push to main"

PURGE_JOB="$(job_block purge-cdn)"
[ -n "$PURGE_JOB" ] || fail "check.yml has no purge-cdn job"
echo "$PURGE_JOB" | grep -qx '    timeout-minutes: 15' || fail "purge-cdn job has no timeout-minutes: 15"

for test_file in "$REPO"/tests/*.test.sh; do
  grep -qxF "          sh tests/$(basename "$test_file")" "$REPO/.github/workflows/check.yml" ||
    fail "check.yml does not run tests/$(basename "$test_file")"
done

echo "PASS workflow.test.sh"
