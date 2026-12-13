#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL_SRC="$REPO_DIR/.agents/skills/homelab"

link_skill() {
  local dst="$1"
  mkdir -p "$(dirname "$dst")"

  if [[ -L "$dst" ]] && [[ "$(readlink "$dst")" == "$SKILL_SRC" ]]; then
    echo "  [ok] $dst -> $SKILL_SRC"
    return
  fi

  if [[ -e "$dst" || -L "$dst" ]]; then
    local backup="${dst}.bak.$(date +%Y%m%d%H%M%S)"
    mv "$dst" "$backup"
    echo "  [backup] $dst -> $backup"
  fi

  ln -s "$SKILL_SRC" "$dst"
  echo "  [link] $dst -> $SKILL_SRC"
}

echo "==> Linking cross-agent homelab skill from $SKILL_SRC"
link_skill "$HOME/.gemini/config/skills/homelab"   # Antigravity
link_skill "$HOME/.agents/skills/homelab"          # Universal / Codex / OpenCode
link_skill "$HOME/.codex/skills/homelab"           # Codex CLI
link_skill "$HOME/.claude/skills/homelab"          # Claude Code
echo "==> Done! All agents can now discover the 'homelab' skill globally."
