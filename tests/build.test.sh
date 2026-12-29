#!/bin/sh
set -eu

REPO="$(CDPATH= cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

fail() { echo "FAIL: $1"; exit 1; }

cp -R "$REPO/skills" "$REPO/scripts" "$REPO/claude-md-snippet.md" "$WORK/"

sh "$WORK/scripts/build.sh"

[ -f "$WORK/manifest.json" ] || fail "manifest.json not written"
[ -f "$WORK/INSTALL.md" ] || fail "INSTALL.md not written"
grep -qF "INSTALL.md?plain=1" "$WORK/INSTALL.md" || fail "INSTALL.md does not point to its source view"
for built in manifest.json INSTALL.md; do
  mode="$(ls -l "$WORK/$built" | cut -c 1-10)"
  [ "$mode" = "-rw-r--r--" ] || fail "$built has mode $mode, not -rw-r--r--"
done

python3 -I - "$WORK" <<'PY' || fail "manifest or bundle does not match the sources"
import hashlib, json, pathlib, sys

root = pathlib.Path(sys.argv[1])
manifest = json.loads((root / "manifest.json").read_text())
expected_sources = [
    "skills/unslop-code/SKILL.md",
    "skills/unslop-docs/SKILL.md",
    "skills/unslop-ui/SKILL.md",
    "claude-md-snippet.md",
]
assert manifest["repo"] == "hokita/unslop-shrimp", manifest["repo"]
assert [f["source"] for f in manifest["files"]] == expected_sources, manifest["files"]

bundle = (root / "INSTALL.md").read_text()
for entry in manifest["files"]:
    data = (root / entry["source"]).read_bytes()
    digest = hashlib.sha256(data).hexdigest()
    assert entry["sha256"] == digest, entry
    assert entry["install"].startswith("~/.claude/"), entry
    header = f"## {entry['install']}\n\nsha256: `{digest}`\n\n````text\n"
    start = bundle.index(header) + len(header)
    end = bundle.index("\n````\n", start) + 1
    inline = bundle[start:end].encode()
    assert hashlib.sha256(inline).hexdigest() == digest, entry["source"]

modes = {f["source"]: f["mode"] for f in manifest["files"]}
assert modes["claude-md-snippet.md"] == "section", modes
assert all(m == "file" for s, m in modes.items() if s != "claude-md-snippet.md"), modes
PY

cp "$WORK/manifest.json" "$WORK/manifest.first"
cp "$WORK/INSTALL.md" "$WORK/INSTALL.first"
sh "$WORK/scripts/build.sh"
cmp -s "$WORK/manifest.json" "$WORK/manifest.first" || fail "build.sh is not repeatable (manifest.json)"
cmp -s "$WORK/INSTALL.md" "$WORK/INSTALL.first" || fail "build.sh is not repeatable (INSTALL.md)"

NO_HASH="$WORK/no-hash"
mkdir -p "$NO_HASH/bin" "$NO_HASH/tree"
cp -R "$REPO/skills" "$REPO/scripts" "$REPO/claude-md-snippet.md" "$NO_HASH/tree/"
echo sentinel > "$NO_HASH/tree/manifest.json"
for tool in sh dirname cut wc tr cat printf mktemp mv rm grep sed; do
  ln -s "$(command -v "$tool")" "$NO_HASH/bin/$tool"
done
if PATH="$NO_HASH/bin" sh "$NO_HASH/tree/scripts/build.sh" >/dev/null 2>&1; then
  fail "build.sh succeeded without a hash tool"
fi
[ "$(cat "$NO_HASH/tree/manifest.json")" = "sentinel" ] || fail "build.sh overwrote manifest.json on failure"

FENCE="$WORK/fence"
mkdir -p "$FENCE"
cp -R "$REPO/skills" "$REPO/scripts" "$REPO/claude-md-snippet.md" "$FENCE/"
printf '````text\n' >> "$FENCE/skills/unslop-ui/SKILL.md"
if sh "$FENCE/scripts/build.sh" >/dev/null 2>"$FENCE/stderr"; then
  fail "build.sh accepted a source with a four-backtick line"
fi
grep -q "skills/unslop-ui/SKILL.md" "$FENCE/stderr" || fail "build.sh did not name the source with a four-backtick line"

echo "PASS build.test.sh"
