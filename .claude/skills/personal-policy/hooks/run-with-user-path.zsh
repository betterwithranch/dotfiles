#!/bin/zsh
set -e

if [[ -f "$HOME/.config/shell/path.zsh" ]]; then
  source "$HOME/.config/shell/path.zsh"
fi

# A python hook script must run under the SAME python the project uses when the
# project has one (its virtualenv), and a global python only when it doesn't.
# A project's .python-version that asdf can't satisfy must never crash a guard
# hook and let it fail open — the guard scripts are stdlib-only, so any working
# interpreter serves; the point is to always have one.
if [[ "$1" == *.py ]]; then
  project_dir="${CLAUDE_PROJECT_DIR:-$PWD}"
  if [[ -n "$VIRTUAL_ENV" && -x "$VIRTUAL_ENV/bin/python3" ]]; then
    hook_python="$VIRTUAL_ENV/bin/python3"
  elif [[ -x "$project_dir/.venv/bin/python3" ]]; then
    hook_python="$project_dir/.venv/bin/python3"
  else
    global_python_version="$(awk '$1 == "python" { print $2; exit }' "$HOME/.tool-versions" 2>/dev/null)"
    hook_python="$HOME/.asdf/installs/python/$global_python_version/bin/python3"
  fi
  exec "$hook_python" "$@"
fi

exec "$@"
