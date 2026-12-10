#!/usr/bin/env bash
set -euo pipefail

repo_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
mode=${1:-install}

if [[ "$mode" != "install" && "$mode" != "--check" ]]; then
  echo "Usage: ./install.sh [--check]" >&2
  exit 2
fi

claude_root=${USE_SKILL_CLAUDE_ROOT:-"$HOME/.claude/skills"}
codex_root=${USE_SKILL_CODEX_ROOT:-"${CODEX_HOME:-$HOME/.codex}/skills"}
agents_root=${USE_SKILL_AGENTS_ROOT:-"$HOME/.agents/skills"}
targets=(
  "$claude_root/use"
  "$codex_root/use"
  "$agents_root/use"
)

failures=0

for target in "${targets[@]}"; do
  if [[ -L "$target" ]]; then
    resolved=$(cd "$(dirname "$target")" && cd "$(readlink "$target")" 2>/dev/null && pwd -P || true)
    if [[ "$resolved" == "$repo_dir" ]]; then
      echo "OK      $target -> $repo_dir"
    else
      echo "CONFLICT $target points to ${resolved:-a missing target}" >&2
      failures=$((failures + 1))
    fi
    continue
  fi

  if [[ -e "$target" ]]; then
    echo "CONFLICT $target already exists and is not this repository" >&2
    failures=$((failures + 1))
    continue
  fi

  if [[ "$mode" == "--check" ]]; then
    echo "MISSING  $target" >&2
    failures=$((failures + 1))
    continue
  fi

  mkdir -p "$(dirname "$target")"
  ln -s "$repo_dir" "$target"
  echo "LINKED   $target -> $repo_dir"
done

if (( failures > 0 )); then
  echo "use-skill installation check failed with $failures conflict(s) or missing target(s)." >&2
  exit 1
fi

if [[ "$mode" == "install" ]]; then
  echo "Installed for Claude Code, Codex, and agents. Start a new task so its skill inventory refreshes."
fi
