#!/bin/sh
set -eu

ROOT="$(CDPATH= cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

. "$ROOT/scripts/sha256.sh"

CDN="https://cdn.jsdelivr.net/gh/hokita/unslop-shrimp@main"
PURGE="https://purge.jsdelivr.net/gh/hokita/unslop-shrimp@main"
ROUNDS=20
REPURGE_AFTER_ROUND=10
SECONDS_BETWEEN_ROUNDS=30
CURL_MAX_SECONDS=30

FILES="manifest.json INSTALL.md $(sed -n 's/.*"source": "\(.*\)",.*/\1/p' manifest.json)"
SERVED="$(mktemp)"
trap 'rm -f "$SERVED"' EXIT

purge() {
  curl -fsS --max-time "$CURL_MAX_SECONDS" -o /dev/null "$PURGE/$1" || echo "purge request failed: $1" >&2
}

stale_files() {
  for file in $FILES; do
    if ! curl -fsSL --max-time "$CURL_MAX_SECONDS" -o "$SERVED" "$CDN/$file"; then
      echo "$file"
      continue
    fi
    served_digest="$(sha256_of "$SERVED")" || return 1
    current_digest="$(sha256_of "$file")" || return 1
    [ "$served_digest" = "$current_digest" ] || echo "$file"
  done
}

for file in $FILES; do
  purge "$file"
done

round=1
while [ "$round" -le "$ROUNDS" ]; do
  sleep "$SECONDS_BETWEEN_ROUNDS"
  stale="$(stale_files)"
  if [ -z "$stale" ]; then
    echo "jsDelivr serves the current copy of all files"
    exit 0
  fi
  if [ "$round" -eq "$REPURGE_AFTER_ROUND" ]; then
    for file in $stale; do
      purge "$file"
    done
  fi
  round=$((round + 1))
done

echo "jsDelivr still serves an old copy after $ROUNDS rounds of $SECONDS_BETWEEN_ROUNDS seconds:" >&2
echo "$stale" >&2
exit 1
