#!/usr/bin/env bash
set -eu
repo=$(cd "$(dirname "$0")/.." && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home" CODEX_HOME="$tmp/custom codex"
unset USE_SKILL_CLAUDE_ROOT USE_SKILL_CODEX_ROOT USE_SKILL_AGENTS_ROOT
bash "$repo/install.sh"
for target in "$HOME/.claude/skills/use" "$CODEX_HOME/skills/use" "$HOME/.agents/skills/use"; do
  test -L "$target"
  cmp "$target/SKILL.md" "$repo/SKILL.md"
done
test ! -e "$HOME/.codex/skills/use"
bash "$repo/install.sh" --check
export USE_SKILL_CODEX_ROOT="$tmp/explicit"
bash "$repo/install.sh"
test -L "$USE_SKILL_CODEX_ROOT/use"
unlink "$USE_SKILL_CODEX_ROOT/use"
mkdir "$USE_SKILL_CODEX_ROOT/use"
if bash "$repo/install.sh"; then exit 1; fi
test -d "$USE_SKILL_CODEX_ROOT/use"
test ! -L "$USE_SKILL_CODEX_ROOT/use"
