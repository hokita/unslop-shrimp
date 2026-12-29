#!/bin/sh
set -eu

REPO="$(CDPATH= cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

fail() { echo "FAIL: $1"; exit 1; }

CDN="https://cdn.jsdelivr.net/gh/hokita/unslop-shrimp@main"
PURGE="https://purge.jsdelivr.net/gh/hokita/unslop-shrimp@main"
EXPECTED_FILES="manifest.json
INSTALL.md
skills/unslop-code/SKILL.md
skills/unslop-docs/SKILL.md
skills/unslop-ui/SKILL.md
claude-md-snippet.md"
ROUNDS=20
REPURGE_AFTER_ROUND=10
SECONDS_BETWEEN_ROUNDS=30

TREE="$WORK/tree"
mkdir "$TREE"
cp -R "$REPO/skills" "$REPO/scripts" "$REPO/claude-md-snippet.md" "$REPO/manifest.json" "$REPO/INSTALL.md" "$TREE/"

STUB="$WORK/stub"
mkdir -p "$STUB/bin"
printf '#!/bin/sh\necho "sleep $1" >> "$STUB/log"\n' > "$STUB/bin/sleep"
cat > "$STUB/bin/curl" <<'STUBEOF'
#!/bin/sh
out=/dev/stdout
url=""
max_time=""
while [ $# -gt 0 ]; do
  case "$1" in
    -o) out="$2"; shift 2 ;;
    --max-time) max_time="$2"; shift 2 ;;
    -*) shift ;;
    *) url="$1"; shift ;;
  esac
done
if [ "$max_time" != 30 ]; then
  echo "curl without --max-time 30: $url" >> "$STUB/log"
  exit 2
fi
echo "$url" >> "$STUB/log"
case "$url" in
  "$STUB_PURGE"/*)
    echo '{}' > "$out"
    ;;
  "$STUB_CDN"/*)
    file="${url#"$STUB_CDN"/}"
    if [ -f "$STUB/failing/$file" ]; then
      cat "$TREE/$file" > "$out"
      exit 22
    fi
    purges="$(grep -cxF "$STUB_PURGE/$file" "$STUB/log" || true)"
    if [ -f "$STUB/stale/$file" ] && [ "$purges" -lt "$(cat "$STUB/fresh-after-purges")" ]; then
      cat "$STUB/stale/$file" > "$out"
    else
      cat "$TREE/$file" > "$out"
    fi
    ;;
  *) exit 22 ;;
esac
STUBEOF
chmod +x "$STUB/bin/curl" "$STUB/bin/sleep"

mark() {
  kind="$1"
  shift
  for file in "$@"; do
    mkdir -p "$STUB/$kind/$(dirname "$file")"
    echo "old copy" > "$STUB/$kind/$file"
  done
}

prepare() {
  rm -rf "$STUB/stale" "$STUB/failing" "$STUB/log"
  mkdir -p "$STUB/stale" "$STUB/failing"
  touch "$STUB/log"
  echo "$1" > "$STUB/fresh-after-purges"
}

run_on_path() {
  STUB="$STUB" TREE="$TREE" STUB_CDN="$CDN" STUB_PURGE="$PURGE" PATH="$2" \
    "$1" "$TREE/scripts/purge-jsdelivr.sh" > "$STUB/out" 2>&1
}

run_purge() { run_on_path sh "$STUB/bin:$PATH"; }

purges_of() { grep -cxF "$PURGE/$1" "$STUB/log" || true; }

sleeps() { grep -c '^sleep ' "$STUB/log" || true; }

sleeps_before_purge_number() {
  awk -v url="$PURGE/$1" -v n="$2" '
    /^sleep / { slept++ }
    $0 == url && ++seen == n { print slept + 0; exit }' "$STUB/log"
}

prefixed() { echo "$EXPECTED_FILES" | sed "s|^|$1/|"; }

prepare 0
run_purge || fail "all-fresh: exit non-zero"
[ "$(cat "$STUB/log")" = "$(prefixed "$PURGE"; echo "sleep $SECONDS_BETWEEN_ROUNDS"; prefixed "$CDN")" ] ||
  fail "all-fresh: expected six purges, one $SECONDS_BETWEEN_ROUNDS-second wait, then six fetches from $CDN"

prepare 99
mark stale manifest.json
if run_purge; then
  fail "one-stale: exit 0 while manifest.json stayed stale"
fi
grep -q "manifest.json" "$STUB/out" || fail "one-stale: output does not name manifest.json"
[ "$(sleeps)" -eq "$ROUNDS" ] || fail "one-stale: waited $(sleeps) times, not $ROUNDS"
[ "$(grep '^sleep ' "$STUB/log" | sort -u)" = "sleep $SECONDS_BETWEEN_ROUNDS" ] ||
  fail "one-stale: a wait was not $SECONDS_BETWEEN_ROUNDS seconds"
[ "$(purges_of manifest.json)" -eq 2 ] || fail "one-stale: manifest.json purged $(purges_of manifest.json) times, not 2"
[ "$(sleeps_before_purge_number manifest.json 2)" = "$REPURGE_AFTER_ROUND" ] ||
  fail "one-stale: second purge came after $(sleeps_before_purge_number manifest.json 2) waits, not $REPURGE_AFTER_ROUND"
[ "$(purges_of INSTALL.md)" -eq 1 ] || fail "one-stale: a fresh file was purged again"

prepare 2
mark stale manifest.json
run_purge || fail "fresh-after-repurge: exit non-zero"

prepare 0
mark failing INSTALL.md
if run_purge; then
  fail "failed-fetch: exit 0 while every download of INSTALL.md failed"
fi
grep -q "INSTALL.md" "$STUB/out" || fail "failed-fetch: output does not name INSTALL.md"

NO_HASH_BIN="$WORK/no-hash-bin"
mkdir -p "$NO_HASH_BIN"
cp "$STUB/bin/curl" "$STUB/bin/sleep" "$NO_HASH_BIN/"
for tool in sh bash dirname sed mktemp cat rm grep; do
  ln -s "$(command -v "$tool")" "$NO_HASH_BIN/$tool"
done
for shell in sh bash; do
  prepare 99
  mark stale $EXPECTED_FILES
  if run_on_path "$shell" "$NO_HASH_BIN"; then
    fail "no-hash ($shell): exit 0 without sha256sum or shasum"
  fi
  grep -q "no sha256sum or shasum on PATH" "$STUB/out" ||
    fail "no-hash ($shell): output does not say the hash tool is missing"
  if grep -q "serves the current copy" "$STUB/out"; then
    fail "no-hash ($shell): reported the CDN copy as current"
  fi
done

echo "PASS purge.test.sh"
