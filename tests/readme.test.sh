#!/bin/sh
set -eu

REPO="$(CDPATH= cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

fail() { echo "FAIL: $1"; exit 1; }

PROMPT="$WORK/prompt.txt"
awk '/^## Install or update/ { section = 1 }
  section && /^```text$/ { inside = 1; next }
  inside && /^```$/ { exit }
  inside { print }' "$REPO/README.md" > "$PROMPT"
[ -s "$PROMPT" ] || fail "no install prompt found in README.md"

MARKER="<!-- end: Skill rules (hokita/unslop-shrimp) -->"
[ "$(tail -n 1 "$REPO/claude-md-snippet.md")" = "$MARKER" ] || fail "claude-md-snippet.md does not end with the end marker"

while IFS= read -r sentence; do
  grep -qF -- "$sentence" "$PROMPT" || fail "prompt lacks: $sentence"
done <<SENTENCES
$MARKER
ends with the first line after
the last non-blank line of the paragraph under its "## UI" heading
copy it to CLAUDE.md in this run's backup folder
the three lines that follow the section
If more than one of these headings exists
ends with "claude-md-snippet.md"
skills-backup-YYYYMMDD-HHMMSS
skills/<skill name>/SKILL.md in this run's backup folder
Never overwrite or delete anything in any backup folder
If that folder already exists
skills/documentation-principles in this run's backup folder
Download and check every entry before writing anything
lacks one of the four install paths
write nothing, tell me which one failed, and stop
INSTALL.md?plain=1
it is the rendered page, not the source
ignoring upper/lower case and spaces
is a symbolic link
For each of the three skill files
start a new Claude Code session
SENTENCES

if grep -qF "/reload-skills" "$PROMPT"; then
  fail "prompt suggests /reload-skills, which does not reload CLAUDE.md"
fi

grep -qF "can serve the old copy for up to 12 hours" "$REPO/README.md" ||
  fail "README does not say how long jsDelivr can stay stale when the purge-cdn job fails"
if grep -qF "after a push at most" "$REPO/README.md"; then
  fail "README still promises jsDelivr is stale for ten minutes at most"
fi

UNINSTALL="$WORK/uninstall.txt"
awk '/^## Uninstall/ { inside = 1; next } inside && /^## / { exit } inside { print }' "$REPO/README.md" > "$UNINSTALL"
grep -qF "If that end line is missing" "$UNINSTALL" || fail "uninstall lacks the range for a section without the end line"
grep -qF "as step 5 of the install prompt defines it" "$UNINSTALL" || fail "uninstall does not point to step 5's section range"
grep -qF "skills-backup-YYYYMMDD-HHMMSS/" "$UNINSTALL" || fail "uninstall does not name the current backup folders"
grep -qF "skills-backup-YYYYMMDD/" "$UNINSTALL" || fail "uninstall does not name the backup folders from before 2026-12-29"
grep -qF "that holds the file" "$UNINSTALL" || fail "uninstall does not say a backup folder holds only the files its run replaced"

echo "PASS readme.test.sh"
