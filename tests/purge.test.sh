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

TREE="$WORK/tree"
mkdir "$TREE"
cp -R "$REPO/skills" "$REPO/scripts" "$REPO/claude-md-snippet.md" "$REPO/manifest.json" "$REPO/INSTALL.md" "$TREE/"

STUB="$WORK/stub"
mkdir -p "$STUB/bin"
printf '#!/bin/sh\n' > "$STUB/bin/sleep"
cat > "$STUB/bin/curl" <<'STUBEOF'
#!/bin/sh
out=/dev/stdout
url=""
while [ $# -gt 0 ]; do
  case "$1" in
    -o) out="$2"; shift 2 ;;
    -*) shift ;;
    *) url="$1"; shift ;;
  esac
done
echo "$url" >> "$STUB/log"
case "$url" in
  "$PURGE"/*)
    echo '{}' > "$out"
    ;;
  "$CDN"/*)
    file="${url#"$CDN"/}"
    purges="$(grep -cxF "$PURGE/$file" "$STUB/log" || true)"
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

run_purge() {
  run_purge_on_path sh "$STUB/bin:$PATH" "$@"
}

run_purge_on_path() {
  script_shell="$1"
  script_path="$2"
  echo "$3" > "$STUB/fresh-after-purges"
  shift 3
  rm -rf "$STUB/stale" "$STUB/log"
  mkdir -p "$STUB/stale"
  touch "$STUB/log"
  for file in "$@"; do
    mkdir -p "$STUB/stale/$(dirname "$file")"
    echo "old copy" > "$STUB/stale/$file"
  done
  STUB="$STUB" TREE="$TREE" CDN="$CDN" PURGE="$PURGE" PATH="$script_path" \
    "$script_shell" "$TREE/scripts/purge-jsdelivr.sh" > "$STUB/out" 2>&1
}

purges_of() { grep -cxF "$PURGE/$1" "$STUB/log" || true; }

run_purge 0 || fail "all-fresh: exit non-zero"
[ "$(grep "^$PURGE/" "$STUB/log")" = "$(echo "$EXPECTED_FILES" | sed "s|^|$PURGE/|")" ] ||
  fail "all-fresh: purge URLs are not the six expected files"

if run_purge 99 manifest.json; then
  fail "one-stale: exit 0 while manifest.json stayed stale"
fi
grep -q "manifest.json" "$STUB/out" || fail "one-stale: output does not name manifest.json"
[ "$(purges_of manifest.json)" -eq 2 ] || fail "one-stale: manifest.json purged $(purges_of manifest.json) times, not 2"
[ "$(purges_of INSTALL.md)" -eq 1 ] || fail "one-stale: a fresh file was purged again"

run_purge 2 manifest.json || fail "fresh-after-repurge: exit non-zero"

NO_HASH_BIN="$WORK/no-hash-bin"
mkdir -p "$NO_HASH_BIN"
cp "$STUB/bin/curl" "$STUB/bin/sleep" "$NO_HASH_BIN/"
for tool in sh bash dirname sed mktemp cat rm grep; do
  ln -s "$(command -v "$tool")" "$NO_HASH_BIN/$tool"
done
for shell in sh bash; do
  if run_purge_on_path "$shell" "$NO_HASH_BIN" 99 $EXPECTED_FILES; then
    fail "no-hash ($shell): exit 0 without sha256sum or shasum"
  fi
  grep -q "no sha256sum or shasum on PATH" "$STUB/out" ||
    fail "no-hash ($shell): output does not say the hash tool is missing"
  if grep -q "serves the current copy" "$STUB/out"; then
    fail "no-hash ($shell): reported the CDN copy as current"
  fi
done

echo "PASS purge.test.sh"
