#!/bin/zsh
set -e

if [[ -f "$HOME/.config/shell/path.zsh" ]]; then
  source "$HOME/.config/shell/path.zsh"
fi

exec "$@"
