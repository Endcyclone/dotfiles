#!/usr/bin/env bash
# ~/.zshrc / ~/.bashrc に shell/functions/*.sh を読み込むローダーを追記する（冪等）
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MARKER_START="# >>> dotfiles (Endcyclone/dotfiles): shell functions >>>"
MARKER_END="# <<< dotfiles (Endcyclone/dotfiles): shell functions <<<"

add_loader() {
  local rc_file="$1"
  [[ -f "$rc_file" ]] || return 0

  if grep -qF "$MARKER_START" "$rc_file" 2>/dev/null; then
    echo "already installed: $rc_file"
    return 0
  fi

  {
    echo ""
    echo "$MARKER_START"
    echo "for f in \"$DOTFILES_DIR/shell/functions\"/*.sh; do"
    echo "  [ -r \"\$f\" ] && source \"\$f\""
    echo "done"
    echo "$MARKER_END"
  } >> "$rc_file"
  echo "installed: $rc_file"
}

add_loader "$HOME/.zshrc"
add_loader "$HOME/.bashrc"
