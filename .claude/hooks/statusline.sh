#!/bin/bash
# Claude Code status line — robbyrussell-style prompt + real context pressure

input=$(cat)

# --- Parse payload ---
CWD=$(echo "$input" | jq -r '.cwd // empty')
SESSION_ID=$(echo "$input" | jq -r '.session_id // empty')
MODEL=$(echo "$input" | jq -r '.model.display_name // empty')

# Bedrock/Vertex hand back a long ARN/resource path as the display name, which eats the
# whole status line and pushes context/cost off-screen. Collapse it to the last segment
# and cap the length so the rest of the line stays visible.
case "$MODEL" in
  arn:*|*/*) MODEL="${MODEL##*/}" ;;
esac
if [ "${#MODEL}" -gt 24 ]; then MODEL="${MODEL:0:23}…"; fi

# Context pressure against the REAL window. used_percentage is computed by Claude Code
# against the actual context window (not a hardcoded 200k), so it's the authoritative
# signal. current_usage is accurate current occupancy. Fall back to older fields if absent.
PCT=$(echo "$input" | jq -r '.context_window.used_percentage // empty' | cut -d. -f1)

# Real window occupancy. current_usage is an OBJECT (input + output + cache tokens); sum
# its parts. Fall back to total_input_tokens, then 0.
USED=$(echo "$input" | jq -r '
  (.context_window.current_usage
    | if type == "object"
      then ((.input_tokens // 0) + (.output_tokens // 0)
            + (.cache_creation_input_tokens // 0) + (.cache_read_input_tokens // 0))
      else . end)
  // .context_window.total_input_tokens // 0')

SIZE=$(echo "$input" | jq -r '.context_window.context_window_size // 200000')
[ -z "$PCT" ] && PCT=$(echo "scale=0; $USED * 100 / $SIZE" | bc)

# "Compact soon" once within ~15% of the window (autocompact fires near the top, so this
# gives lead time). Keyed off real pressure, NOT the latching exceeds_200k_tokens flag.
if [ "$PCT" -ge 80 ]; then NEAR_COMPACT="true"; else NEAR_COMPACT="false"; fi

COST=$(echo "$input" | jq -r '.cost.total_cost_usd // 0')
ADDED=$(echo "$input" | jq -r '.cost.total_lines_added // 0')
REMOVED=$(echo "$input" | jq -r '.cost.total_lines_removed // 0')

format_tokens() {
  local t=$1
  if [ "$t" -ge 1000000 ]; then printf "%.1fM" "$(echo "scale=1; $t/1000000" | bc)"
  elif [ "$t" -ge 1000 ]; then printf "%.0fk" "$(echo "scale=0; $t/1000" | bc)"
  else printf "%d" "$t"; fi
}
USED_DISPLAY=$(format_tokens "$USED")
SIZE_DISPLAY=$(format_tokens "$SIZE")

# --- Git branch ---
GIT_BRANCH=$(cd "$CWD" 2>/dev/null && git branch 2>/dev/null | grep '^\*' | sed 's/^\* //')

# --- Persist tokens for SessionEnd tracking; preserve skill info ---
if [ -n "$SESSION_ID" ]; then
  STATE_DIR="$HOME/.claude/session-state"
  mkdir -p "$STATE_DIR"
  STATE_FILE="$STATE_DIR/${SESSION_ID}.json"
  EXISTING_SKILL=""
  EXISTING_SKILL_TIME="0"
  if [ -f "$STATE_FILE" ]; then
    EXISTING_SKILL=$(jq -r '.active_skill // empty' "$STATE_FILE" 2>/dev/null)
    EXISTING_SKILL_TIME=$(jq -r '.skill_timestamp // 0' "$STATE_FILE" 2>/dev/null)
  fi
  jq -n --arg skill "$EXISTING_SKILL" --argjson skill_ts "$EXISTING_SKILL_TIME" \
    --argjson used "$USED" --arg cwd "$CWD" \
    '{active_skill: $skill, skill_timestamp: $skill_ts, used_tokens: $used, cwd: $cwd}' \
    > "$STATE_FILE"
fi

# --- Active skill (shown if used within last 5 min) ---
ACTIVE_SKILL=""
if [ -n "$SESSION_ID" ]; then
  STATE_FILE="$HOME/.claude/session-state/${SESSION_ID}.json"
  if [ -f "$STATE_FILE" ]; then
    SKILL_NAME=$(jq -r '.active_skill // empty' "$STATE_FILE" 2>/dev/null)
    SKILL_TIME=$(jq -r '.skill_timestamp // 0' "$STATE_FILE" 2>/dev/null)
    NOW=$(date +%s)
    if [ -n "$SKILL_NAME" ] && [ "$((NOW - SKILL_TIME))" -lt 300 ]; then
      ACTIVE_SKILL="$SKILL_NAME"
    fi
  fi
fi

# --- Progress bar (15 wide), colored by real pressure ---
BAR_SIZE=15
FILLED=$((PCT * BAR_SIZE / 100))
[ "$FILLED" -gt "$BAR_SIZE" ] && FILLED=$BAR_SIZE
[ "$FILLED" -lt 0 ] && FILLED=0
BAR=$(printf '%*s' "$FILLED" | tr ' ' '█')
EMPTY=$(printf '%*s' "$((BAR_SIZE - FILLED))" | tr ' ' '░')
if [ "$NEAR_COMPACT" = "true" ]; then BAR_COLOR="\033[31m"   # Red
elif [ "$PCT" -ge 60 ]; then BAR_COLOR="\033[33m"            # Yellow
else BAR_COLOR="\033[32m"; fi                                # Green

# --- Colors ---
RESET="\033[0m"; GREEN_BOLD="\033[1;32m"; CYAN="\033[36m"
BLUE_BOLD="\033[1;34m"; RED="\033[31m"; DIM="\033[2;37m"; MAGENTA="\033[35m"

DIR_NAME=$(basename "$CWD")

# --- Build line ---
OUTPUT="${GREEN_BOLD}➜${RESET}  ${CYAN}${DIR_NAME}${RESET}"
[ -n "$GIT_BRANCH" ] && OUTPUT="${OUTPUT} ${BLUE_BOLD}git:(${RED}${GIT_BRANCH}${BLUE_BOLD})${RESET}"
[ -n "$MODEL" ] && OUTPUT="${OUTPUT} ${DIM}${MODEL}${RESET}"

# Context: bar + real tokens/window; warn marker when over the 200k threshold
OUTPUT="${OUTPUT} ${BAR_COLOR}[${BAR}${EMPTY}]${RESET} ${BAR_COLOR}${USED_DISPLAY}/${SIZE_DISPLAY}${RESET}"
[ "$NEAR_COMPACT" = "true" ] && OUTPUT="${OUTPUT} ${RED}⚠compact${RESET}"

# Session cost + lines changed
COST_FMT=$(printf "%.2f" "$COST")
OUTPUT="${OUTPUT} ${DIM}\$${COST_FMT} +${ADDED}/-${REMOVED}${RESET}"

[ -n "$ACTIVE_SKILL" ] && OUTPUT="${OUTPUT} ${MAGENTA}[${ACTIVE_SKILL}]${RESET}"

printf "%b" "$OUTPUT"
