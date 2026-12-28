#!/bin/sh
set -eu

REPO="$(CDPATH= cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

fail() { echo "FAIL: $1"; exit 1; }

cp -R "$REPO/skills" "$REPO/scripts" "$REPO/claude-md-snippet.md" "$WORK/"
rm -f "$WORK/manifest.json" "$WORK/INSTALL.md"

sh "$WORK/scripts/build.sh"

[ -f "$WORK/manifest.json" ] || fail "manifest.json not written"
[ -f "$WORK/INSTALL.md" ] || fail "INSTALL.md not written"

python3 -I - "$WORK" <<'PY' || fail "manifest or bundle does not match the sources"
import hashlib, json, pathlib, sys

root = pathlib.Path(sys.argv[1])
manifest = json.loads((root / "manifest.json").read_text())
expected_sources = [
    "skills/documentation-principles/SKILL.md",
    "skills/unslop-code/SKILL.md",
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

echo "PASS build.test.sh"
