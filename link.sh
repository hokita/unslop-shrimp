#!/bin/sh
set -eu

REPO="$(CDPATH= cd "$(dirname "$0")" && pwd)"
SKILLS_DIR="$HOME/.claude/skills"

link_skill() {
  src="$REPO/skills/$1"
  dst="$SKILLS_DIR/$1"

  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
    echo "ok       $dst"
    return
  fi
  if [ -L "$dst" ]; then
    rm "$dst"
    ln -s "$src" "$dst"
    echo "relink   $dst"
    return
  fi
  if [ -e "$dst" ]; then
    echo "refused  $dst is a real file or folder; move it outside $SKILLS_DIR and re-run" >&2
    return 1
  fi
  ln -s "$src" "$dst"
  echo "link     $dst"
}

mkdir -p "$SKILLS_DIR"
status=0
for name in documentation-principles unslop-code unslop-ui; do
  link_skill "$name" || status=1
done
exit "$status"
