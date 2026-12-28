#!/bin/sh
set -eu

REPO="$(CDPATH= cd "$(dirname "$0")/.." && pwd)"
FAKE_HOME="$(mktemp -d)"
trap 'rm -rf "$FAKE_HOME"' EXIT

fail() { echo "FAIL: $1"; exit 1; }
SKILLS="$FAKE_HOME/.claude/skills"

HOME="$FAKE_HOME" sh "$REPO/link.sh" >/dev/null
for name in documentation-principles unslop-code unslop-ui; do
  [ -L "$SKILLS/$name" ] || fail "$name is not a symlink"
  [ "$(readlink "$SKILLS/$name")" = "$REPO/skills/$name" ] || fail "$name points elsewhere"
done

second_run="$(HOME="$FAKE_HOME" sh "$REPO/link.sh")"
echo "$second_run" | grep -q "^ok .*unslop-ui$" || fail "re-run did not report ok"

rm "$SKILLS/unslop-code"
ln -s /nonexistent "$SKILLS/unslop-code"
HOME="$FAKE_HOME" sh "$REPO/link.sh" >/dev/null
[ "$(readlink "$SKILLS/unslop-code")" = "$REPO/skills/unslop-code" ] || fail "stale symlink not repointed"

rm "$SKILLS/unslop-ui"
mkdir "$SKILLS/unslop-ui"
echo local > "$SKILLS/unslop-ui/SKILL.md"
if HOME="$FAKE_HOME" sh "$REPO/link.sh" >/dev/null 2>&1; then
  fail "link.sh replaced a real directory"
fi
[ "$(cat "$SKILLS/unslop-ui/SKILL.md")" = "local" ] || fail "real directory was modified"
ls "$SKILLS" | grep -q backup && fail "a backup was created inside the skills folder"

echo "PASS link.test.sh"
