ulimit -n 65536

export XDG_CONFIG_HOME="$HOME/.config"
if [[ -f "$XDG_CONFIG_HOME/shell/path.zsh" ]]; then
  source "$XDG_CONFIG_HOME/shell/path.zsh"
fi

# Zsh history settings
setopt HIST_IGNORE_ALL_DUPS
setopt HIST_REDUCE_BLANKS
setopt SHARE_HISTORY
setopt INC_APPEND_HISTORY

export RIPGREP_CONFIG_PATH="$HOME/.ripgreprc"
export OBJC_DISABLE_INITIALIZE_FORK_SAFETY=YES
export HOMEBREW_NO_AUTO_UPDATE=1
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="robbyrussell"

installOhMyZsh() {
  sh -c "$(curl -fsSL https://raw.github.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
}


export COMPOSE_BAKE=true

alias cdk="npx cdk"
alias dbm="bundle exec rails db:migrate"
alias s="bundle exec rspec spec"
alias pspec="bin/pspec"
alias vim=nvim
alias cat="bat"
alias tmux="TERM=screen-256color-bce tmux"
alias mux="tmuxinator"
alias rspec="bundle exec rspec"

alias pips="pipenv shell"
alias pm="python manage.py"
alias psh="python manage.py shell"
# requires django-extensions
alias pshp="python manage.py shell_plus"

# dotfile repo
alias config='/usr/bin/git --git-dir=$HOME/.dotfiles/ --work-tree=$HOME'
alias brewdump='brew bundle dump --force'

alias dcw="docker compose watch"
alias gbdm='gfa && git branch --merged main | grep -v "^\*\|main" | xargs -r git branch -d'
alias lg=lazygit
alias lazycfg='GIT_DIR=$HOME/.dotfiles GIT_WORK_TREE=$HOME GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=status.showUntrackedFiles GIT_CONFIG_VALUE_0=all lg'
alias lcg=lazycfg

# Snapshot working tree into a stash without reverting local changes
alias gstcp='git stash store -m "checkpoint: $(git branch --show-current)" "$(git stash create)"'

# Zsh plugins
plugins=(aws asdf brew direnv docker docker-compose eza fzf gh git golang kubectl macos npm pip pipenv rails ruby terraform tmux tmuxinator uv yarn)
source "$ZSH/oh-my-zsh.sh"

if command -v ngrok &>/dev/null; then
  eval "$(ngrok completion)"
fi

export PATH="$PATH:$(yarn global bin)"
export ASDF_NODEJS_LEGACY_FILE_DYNAMIC_STRATEGY=latest_installed

# Zoxide - smart cd
eval "$(zoxide init zsh)"

autoload -U edit-command-line
bindkey -M vicmd v edit-command-line
set -o vi

fix-ghostty(){
  rm -rf ~/Library/Saved\ Application\ State/com.mitchellh.ghostty.savedState
  echo "Ghostty saved state cleared. Relaunch Ghostty now."
}

dcleanup(){
  echo "removing containers"
  docker container prune -f
  echo "removing images"
  # this will remove stopped worktrees along with all other inactive images
  docker image prune -af
  echo "removing volumes"
  docker volume prune -f
  echo "pruning builder"
  docker builder prune -f
}

# Pi coding agent, sandboxed in Docker (see ~/.config/pi/Dockerfile).
# Pi sees only the current directory; logins persist in the pi-agent-home volume.
pibox-build() {
  docker build --pull "$@" -t pi-sandbox -f "$HOME/.config/pi/Dockerfile" "$HOME/.config/pi"
}

pibox() {
  docker run --rm -it \
    -v "$PWD:/workspace" \
    -v pi-agent-home:/root/.pi/agent \
    -v "$HOME/.config/pi/models.json:/root/.pi/agent/models.json:ro" \
    pi-sandbox "$@"
}

# Claude Code on a local LM Studio model. Settings apply to this session only,
# so regular `claude` sessions keep their own model and auto-compact window.
# Override the model with CLAUDE_LOCAL_MODEL=<id from /v1/models> claude-local
claude-local() {
  local model="${CLAUDE_LOCAL_MODEL:-qwen3-coder-next-mlx}"
  ANTHROPIC_BASE_URL="http://localhost:1234" \
  ANTHROPIC_AUTH_TOKEN="lmstudio" \
  ANTHROPIC_API_KEY="" \
  CLAUDE_CODE_ATTRIBUTION_HEADER=0 \
  ANTHROPIC_DEFAULT_HAIKU_MODEL="$model" \
  CLAUDE_CODE_SUBAGENT_MODEL="$model" \
  CLAUDE_CODE_AUTO_COMPACT_WINDOW=131072 \
  claude --model "$model" "$@"
}

# Run Claude Code for this repo as a Remote Control server (new worktree per session)
claude-rc() {
  claude remote-control --spawn worktree "$@"
}

# Preferred editor for local and remote sessions
 if [[ -n $SSH_CONNECTION ]]; then
   export EDITOR='vim'
 else
   export EDITOR='nvim'
 fi

# tabtab source for packages
# uninstall by removing these lines
[[ -f ~/.config/tabtab/__tabtab.zsh ]] && . ~/.config/tabtab/__tabtab.zsh || true

# fzf Solarized Dark colors
export FZF_DEFAULT_OPTS='
  --color=bg+:#073642,bg:#002b36,spinner:#719e07,hl:#586e75
  --color=fg:#839496,header:#586e75,info:#cb4b16,pointer:#719e07
  --color=marker:#719e07,fg+:#839496,prompt:#719e07,hl+:#719e07
'

# Yazi
function y() {
	local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
	yazi "$@" --cwd-file="$tmp"
	if cwd="$(command cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
		builtin cd -- "$cwd"
	fi
	rm -f -- "$tmp"
}

#export CLAUDE_CODE_USE_BEDROCK=1
#export AWS_DEFAULT_REGION='us-west-2'
#export ANTHROPIC_MODEL='default'
#export ANTHROPIC_SMALL_FAST_MODEL='default'
#
# Using the 'source' command (more readable in scripts)
if [[ -f ~/.zshrc.local ]]; then
  source ~/.zshrc.local
fi
# Load .env.claude from git root, or the current directory outside a repo
load_claude_env() {
  local env_dir
  env_dir=$(git rev-parse --show-toplevel 2>/dev/null) || env_dir=$PWD
  : "${env_dir:=$PWD}"
  if [ -f "$env_dir/.env.claude" ]; then
    # Reject .env.claude files that set dangerous variables
    if grep -qiE '^\s*(export\s+)?(PATH|LD_PRELOAD|LD_LIBRARY_PATH|DYLD_|HOME|SHELL|USER)=' "$env_dir/.env.claude"; then
      echo "Warning: $env_dir/.env.claude contains unsafe variable assignments. Skipping."
      return 1
    fi
    set -a
    source "$env_dir/.env.claude"
    set +a
  fi
}

# Every backend-related env var any Claude Code backend below sets. Listed once
# so the reset is exhaustive — no backend can leak routing/model state into
# another, and a pane carrying legacy values self-heals on the next call.
claude_reset_env() {
  unset \
    ANTHROPIC_BASE_URL ANTHROPIC_API_KEY ANTHROPIC_AUTH_TOKEN \
    ANTHROPIC_MODEL ANTHROPIC_DEFAULT_OPUS_MODEL \
    ANTHROPIC_DEFAULT_OPUS_MODEL_NAME ANTHROPIC_DEFAULT_OPUS_MODEL_SUPPORTED_CAPABILITIES \
    ANTHROPIC_VERTEX_PROJECT_ID \
    CLAUDE_CODE_USE_BEDROCK CLAUDE_CODE_USE_VERTEX \
    CLAUDE_CODE_API_KEY CLAUDE_CODE_DISABLE_LOGIN \
    CLAUDE_CODE_MODEL CLAUDE_CODE_SUBAGENT_MODEL \
    CLOUD_ML_REGION ENABLE_TOOL_SEARCH
}

# 1. The Core Function
claude() {
  # Backend is chosen by an explicit per-call flag (the aliases pass --backend=),
  # never an ambient env var. A value left in a pane therefore can't misroute a
  # bare `claude`, which always defaults to subscription.
  local backend=subscription
  case "$1" in
    --backend=*) backend="${1#--backend=}"; shift ;;
  esac

  # Reset every backend var first, then set only what the chosen backend needs.
  claude_reset_env

  case "$backend" in
    subscription)
      echo "🔐 Mode: Anthropic subscription (Claude.ai login)"
      ;;
    bedrock)
      export CLAUDE_CODE_USE_BEDROCK=true
      export AWS_REGION="us-west-2"
      export AWS_PROFILE="sanctum"
      # Pin the `opus` alias to the Bedrock inference-profile ARN. The [1m] suffix
      # gives Claude Code the real 1M context window (it strips the suffix before
      # calling Bedrock); _SUPPORTED_CAPABILITIES re-enables effort/thinking that an
      # opaque ARN can't be pattern-matched to. Selecting the `opus` alias (not the
      # raw ARN) is what routes through these — a directly-selected ARN bypasses them.
      export ANTHROPIC_MODEL="opus"
      export ANTHROPIC_DEFAULT_OPUS_MODEL="${SANCTUM_BEDROCK_OPUS_ARN}[1m]"
      export ANTHROPIC_DEFAULT_OPUS_MODEL_NAME='Opus 4.8 (Bedrock)'
      export ANTHROPIC_DEFAULT_OPUS_MODEL_SUPPORTED_CAPABILITIES='effort,xhigh_effort,max_effort,thinking,adaptive_thinking,interleaved_thinking'
      echo "☁️  Mode: AWS Bedrock $ANTHROPIC_MODEL"
      ;;
    vertex)
      export CLAUDE_CODE_USE_VERTEX=1
      export CLOUD_ML_REGION=global
      export ANTHROPIC_VERTEX_PROJECT_ID="claude-code-vertex-493516"
      export ANTHROPIC_MODEL="claude-opus-4-6"
      export ANTHROPIC_DEFAULT_OPUS_MODEL="claude-opus-4-6"
      echo "☁️  Mode: GCP Vertex AI $ANTHROPIC_MODEL"
      ;;
    ollama)
      export ENABLE_TOOL_SEARCH=true
      export CLAUDE_CODE_DISABLE_LOGIN=true
      export ANTHROPIC_BASE_URL="http://localhost:1234"
      export ANTHROPIC_AUTH_TOKEN=lmstudio
      echo "🚀 Mode: Local Ollama (Qwen 32B)"
      ;;
    mlx)
      export CLAUDE_CODE_DISABLE_LOGIN=true
      export ANTHROPIC_BASE_URL="http://localhost:7080"
      export CLAUDE_CODE_API_KEY="mlx"
      export ANTHROPIC_MODEL="deepseek-r1-70b"
      export CLAUDE_CODE_MODEL="deepseek-r1-70b"
      export CLAUDE_CODE_SUBAGENT_MODEL="deepseek-r1-70b"
      echo "🧠 Mode: Local MLX (DeepSeek 70B)"
      ;;
    *)
      echo "Unknown backend: $backend (expected subscription|bedrock|vertex|ollama|mlx)" >&2
      return 1
      ;;
  esac

  # Now load project-specific envs (Bugsnag, etc.)
  load_claude_env
  local logfire_token
  if command -v op >/dev/null 2>&1; then
    logfire_token="$(op read "${CLAUDE_LOGFIRE_OP_REF:-op://Personal/claude-logfire-local/credential}" 2>/dev/null)"
  fi
  if [ -n "$logfire_token" ]; then
    CLAUDE_CODE_ENABLE_TELEMETRY=1 \
    OTEL_EXPORTER_OTLP_HEADERS="Authorization=$logfire_token" \
    OTEL_RESOURCE_ATTRIBUTES="deployment.environment.name=local,machine=$(scutil --get LocalHostName 2>/dev/null)" \
    command claude --plugin-dir "$HOME/dev/planbuild" "$@"
  else
    command claude --plugin-dir "$HOME/dev/planbuild" "$@"
  fi
}

# 2. Simplified Aliases
alias claude-ollama='claude --backend=ollama'
alias claude-mlx='claude --backend=mlx'
alias claude-bedrock='claude --backend=bedrock'
alias claude-sub='claude --backend=subscription'
alias gclaude='claude --backend=vertex'

# Load .env.claude from git root for Codex as well
codex() {
  load_claude_env
  command codex "$@"
}

# Load .env.claude from git root for Antigravity (agy) as well
agy() {
  load_claude_env
  if [ $# -eq 0 ]; then
    command agy .
  else
    command agy "$@"
  fi
}


# Enable task autocompletion
if type task &>/dev/null; then
    eval "$(task --completion zsh)"
fi

# Auto-open tmux when ghostty opens
if command -v tmux >/dev/null 2>&1; then
  if [ -z "$TMUX" ] && [ -n "$PS1" ]; then
    tmux attach || tmux new-session
  fi
fi

# Added by LM Studio CLI (lms)
export PATH="$PATH:/Users/craigisrael/.lmstudio/bin"
# End of LM Studio CLI section


# Added by Antigravity CLI installer
export PATH="/Users/craigisrael/.local/bin:$PATH"

# Hand-written scripts, tracked in the dotfiles repo. Ahead of .local/bin so our
# own scripts win over anything an installer drops there.
export PATH="$HOME/bin:$PATH"

if type opencode &>/dev/null; then
    eval "$(opencode completion --shell zsh)"
fi
