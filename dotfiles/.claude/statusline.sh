#!/usr/bin/env bash
# Claude Code status line
# Line 1: model (effort) | dir (branch*) git diff | worktree/agent
# Line 2: context bar | cost · duration | 5h / 7d rate limits with pace
input=$(cat)

# ---------- read everything in one jq pass ----------
IFS=$'\t' read -r model effort cwd size used pct cost dur_ms \
  rl5_pct rl5_reset rl7_pct rl7_reset agent wt_name wt_branch < <(
  jq -r '
    (.context_window // {}) as $c
    | ($c.current_usage // {}) as $u
    | [
        (.model.display_name // "?"),
        (.effort.level // ""),
        (.workspace.current_dir // .cwd // "."),
        ($c.context_window_size // 0),
        (($u.input_tokens // 0) + ($u.cache_creation_input_tokens // 0) + ($u.cache_read_input_tokens // 0)),
        ($c.used_percentage // ""),
        (.cost.total_cost_usd // 0),
        (.cost.total_duration_ms // 0),
        (.rate_limits.five_hour.used_percentage // ""),
        (.rate_limits.five_hour.resets_at // ""),
        (.rate_limits.seven_day.used_percentage // ""),
        (.rate_limits.seven_day.resets_at // ""),
        (.agent.name // ""),
        (.worktree.name // .workspace.git_worktree // ""),
        (.worktree.branch // "")
      ]
    | map(tostring | if . == "" then "-" else . end) | @tsv
  ' <<<"$input"
)
un() { [ "$1" = "-" ] && echo "" || echo "$1"; }   # "-" placeholder -> empty
effort=$(un "$effort"); pct=$(un "$pct"); agent=$(un "$agent")
wt_name=$(un "$wt_name"); wt_branch=$(un "$wt_branch")
rl5_pct=$(un "$rl5_pct"); rl5_reset=$(un "$rl5_reset")
rl7_pct=$(un "$rl7_pct"); rl7_reset=$(un "$rl7_reset")

# ---------- colors ----------
R=$'\033[0m'; DIM=$'\033[2m'; BOLD=$'\033[1m'
GRN=$'\033[32m'; YEL=$'\033[33m'; RED=$'\033[31m'
CYN=$'\033[36m'; MAG=$'\033[35m'; BLU=$'\033[34m'
level_color() {   # $1 = percent
  if   [ "$1" -lt 50 ]; then printf '%s' "$GRN"
  elif [ "$1" -lt 80 ]; then printf '%s' "$YEL"
  else                       printf '%s' "$RED"; fi
}
SEP="${DIM} │ ${R}"

# ---------- context window ----------
if [ -z "$pct" ] && [ "$size" -gt 0 ]; then pct=$(( used * 100 / size )); fi
pct=${pct%.*}; pct=${pct:-0}
if [ "$used" -eq 0 ] && [ "$size" -gt 0 ]; then used=$(( size * pct / 100 )); fi

bar() {   # $1 = percent, $2 = width
  local p=$1 w=$2 filled i out=""
  filled=$(( (p * w + 50) / 100 )); [ "$filled" -gt "$w" ] && filled=$w
  for (( i = 0; i < w; i++ )); do
    if [ "$i" -lt "$filled" ]; then
      # gradient: each cell colored by its own position
      out+="$(level_color $(( (i + 1) * 100 / w )))▰"
    else
      out+="${DIM}▱"
    fi
  done
  printf '%s%s' "$out" "$R"
}
ctx="$(bar "$pct" 10) $(level_color "$pct")${pct}%${R} ${DIM}$(( used / 1000 ))k/$(( size / 1000 ))k${R}"

# ---------- git (cached 5s per directory) ----------
git_part=""
if git -C "$cwd" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  cache_dir="${XDG_RUNTIME_DIR:-/tmp}/claude-statusline"; mkdir -p "$cache_dir"
  cache="$cache_dir/$(printf '%s' "$cwd" | md5sum | cut -c1-16)"
  now=$(date +%s)
  if [ -f "$cache" ] && [ $(( now - $(stat -c %Y "$cache") )) -lt 5 ]; then
    git_part=$(cat "$cache")
  else
    branch=$(git -C "$cwd" symbolic-ref --short -q HEAD || git -C "$cwd" rev-parse --short HEAD 2>/dev/null)
    dirty=""; [ -n "$(git -C "$cwd" status --porcelain 2>/dev/null | head -1)" ] && dirty="${YEL}*${R}"
    read -r files adds dels < <(git -C "$cwd" diff HEAD --numstat 2>/dev/null |
      awk '{f++; a+=$1; d+=$2} END {print f+0, a+0, d+0}')
    git_part=" ${MAG}(${branch}${R}${dirty}${MAG})${R}"
    [ "${files:-0}" -gt 0 ] && git_part+=" ${DIM}${files}f${R} ${GRN}+${adds}${R} ${RED}-${dels}${R}"
    printf '%s' "$git_part" > "$cache"
  fi
fi

# ---------- worktree / agent (only when active) ----------
extra=""
[ -n "$wt_name" ] && extra+="${SEP}${BLU}⚙ worktree:${wt_name}${wt_branch:+ (${wt_branch})}${R}"
[ -n "$agent" ]   && extra+="${SEP}${BLU}⚙ ${agent}${R}"

# ---------- cost & duration (hidden while zero) ----------
fmt_dur() {   # seconds -> 1h05m / 14m / 42s
  local s=$1
  if   [ "$s" -ge 86400 ]; then printf '%dd%02dh' $(( s / 86400 )) $(( s % 86400 / 3600 ))
  elif [ "$s" -ge 3600 ]; then printf '%dh%02dm' $(( s / 3600 )) $(( s % 3600 / 60 ))
  elif [ "$s" -ge 60 ];   then printf '%dm' $(( s / 60 ))
  else                         printf '%ds' "$s"; fi
}
cost_part=""
dur_s=$(( ${dur_ms%.*} / 1000 ))
if awk "BEGIN {exit !($cost > 0)}"; then
  cc=$YEL; awk "BEGIN {exit !($cost > 10)}" && cc=$RED
  cost_part="${cc}$(printf '$%.2f' "$cost")${R}"
fi
if [ "$dur_s" -gt 0 ]; then
  cost_part+="${cost_part:+ ${DIM}·${R} }${DIM}$(fmt_dur "$dur_s")${R}"
fi

# ---------- rate limits with pace ----------
# pace = used% - elapsed% of the window. Positive = burning faster than sustainable.
rate() {   # $1 label, $2 used%, $3 resets_at (epoch s), $4 window length (s)
  local label=$1 used=${2%.*} reset=${3%.*} win=$4 now left elapsed pace out
  [ -z "$used" ] && return
  now=$(date +%s)
  out="${DIM}${label}${R} $(level_color "$used")${used}%${R}"
  if [ -n "$reset" ]; then
    left=$(( reset - now )); [ "$left" -lt 0 ] && left=0
    elapsed=$(( (win - left) * 100 / win ))
    pace=$(( used - elapsed ))
    if   [ "$pace" -ge 5 ];  then out+=" ${RED}⇡${pace}%${R}"
    elif [ "$pace" -le -5 ]; then out+=" ${GRN}⇣${pace#-}%${R}"
    fi
    out+=" ${DIM}↻$(fmt_dur "$left")${R}"
  fi
  printf '%s' "$out"
}
rl=""
r5=$(rate 5h "$rl5_pct" "$rl5_reset" 18000);  [ -n "$r5" ] && rl+="${SEP}${r5}"
r7=$(rate 7d "$rl7_pct" "$rl7_reset" 604800); [ -n "$r7" ] && rl+="${SEP}${r7}"

# ---------- output ----------
model_part="${BOLD}${CYN}${model}${R}"; [ -n "$effort" ] && model_part+=" ${DIM}(${effort})${R}"
printf '%s%s%s%s\n' "$model_part" "$SEP" "$(basename "$cwd")" "$git_part$extra"
printf '%s%s%s\n' "$ctx" "${cost_part:+$SEP$cost_part}" "$rl"
