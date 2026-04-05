ulimit -n 65536

export PATH="$HOME/.local/bin:/usr/local/opt/openssl/bin:$PATH"
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/local/sbin:$PATH"

# Adds lsp to path for claude
export PATH="$HOME/.local/share/nvim/mason/bin:$PATH"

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
    docker rm -v $(docker ps --filter status=exited -q 2>/dev/null) 2>/dev/null
    echo "removing images"
    docker rmi $(docker images --filter dangling=true -q 2>/dev/null) 2>/dev/null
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
# Load .env.claude from git root for Claude Code MCP servers
load_claude_env() {
  local git_root
  git_root=$(git rev-parse --show-toplevel 2>/dev/null)
  if [ -n "$git_root" ] && [ -f "$git_root/.env.claude" ]; then
    # Reject .env.claude files that set dangerous variables
    if grep -qiE '^\s*(export\s+)?(PATH|LD_PRELOAD|LD_LIBRARY_PATH|DYLD_|HOME|SHELL|USER)=' "$git_root/.env.claude"; then
      echo "Warning: $git_root/.env.claude contains unsafe variable assignments. Skipping."
      return 1
    fi
    set -a
    source "$git_root/.env.claude"
    set +a
  fi
}

# 1. The Core Function
claude() {
  # Set defaults if nothing is specified
  : "${CLAUDE_BACKEND:=bedrock}" 

  if [ "$CLAUDE_BACKEND" = "ollama" ]; then
    export ENABLE_TOOL_SEARCH=true
    export CLAUDE_CODE_DISABLE_LOGIN=true
    export ANTHROPIC_BASE_URL="http://localhost:1234"
    export ANTHROPIC_AUTH_TOKEN=lmstudio
#    export CLAUDE_CODE_API_KEY="ollama"
    unset ANTHROPIC_API_KEY
 #   export CLAUDE_CODE_MODEL="qwen-128k"
 #   export CLAUDE_CODE_SUBAGENT_MODEL="qwen-128k"
 #   export ANTHROPIC_DEFAULT_HAIKU_MODEL="qwen-128k"
 #   export ANTHROPIC_DEFAULT_SONNET_MODEL="qwen-128k"
 #   export ANTHROPIC_DEFAULT_OPUS_MODEL="qwen-128k"
 #   export ANTHROPIC_MODEL="qwen-128k"
    unset CLAUDE_CODE_USE_BEDROCK
    echo "🚀 Mode: Local Ollama (Qwen 32B)"
  elif [ "$CLAUDE_BACKEND" = "mlx" ]; then
    export CLAUDE_CODE_DISABLE_LOGIN=true
    export ANTHROPIC_BASE_URL="http://localhost:7080"
    export CLAUDE_CODE_API_KEY="mlx"
    unset ANTHROPIC_API_KEY
    unset CLAUDE_CODE_USE_BEDROCK
    export ANTHROPIC_MODEL="deepseek-r1-70b"
    export CLAUDE_CODE_MODEL="deepseek-r1-70b"
    export CLAUDE_CODE_SUBAGENT_MODEL="deepseek-r1-70b"
    echo "🧠 Mode: Local MLX (DeepSeek 70B)"
  else
    unset ANTHROPIC_BASE_URL ANTHROPIC_API_KEY CLAUDE_CODE_DISABLE_LOGIN
    export CLAUDE_CODE_USE_BEDROCK=true
    export AWS_REGION="us-west-2"
    export AWS_PROFILE="sanctum"
    echo "☁️  Mode: AWS Bedrock $ANTHROPIC_MODEL"
  fi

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
alias claude-ollama='CLAUDE_BACKEND=ollama claude'
alias claude-mlx='CLAUDE_BACKEND=mlx claude'
alias claude-bedrock='CLAUDE_BACKEND=bedrock claude'

# Enable task autocompletion
if type task &>/dev/null; then
    eval "$(task --completion zsh)"
fi

# Auto-open tmux when ghostty opens
if command -v tmux >/dev/null 2>&1; then
  if [ -z "$TMUX" ] && [ -n "$PS1" ]; then
    tmux attach || tmux new
  fi
fi

# Added by LM Studio CLI (lms)
export PATH="$PATH:/Users/craigisrael/.lmstudio/bin"
# End of LM Studio CLI section

