#!/bin/sh
input=$(cat)

# Make ${#var} and wc -m count characters, not bytes (e.g. non-ASCII paths)
export LC_ALL=en_US.UTF-8

model=$(echo "$input" | jq -r '.model.display_name // empty')
effort=$(echo "$input" | jq -r '.effort.level // empty')
thinking=$(echo "$input" | jq -r '.thinking.enabled // empty')
cwd=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // empty')
used_pct=$(echo "$input" | jq -r '.context_window.used_percentage // empty')
total_tokens=$(echo "$input" | jq -r '.context_window.total_input_tokens // empty')
window_size=$(echo "$input" | jq -r '.context_window.context_window_size // empty')

# Token count, short form:
#   842      -> 842
#   8421     -> 8.42k   (two decimals below 10k)
#   84213    -> 84k     (whole k up to 1m)
#   1250000  -> 1.25m   (two decimals from 1m)
#   1000000  -> 1m      (".00" is dropped)
fmt_tokens() {
    awk -v t="$1" 'BEGIN {
        if (t < 1000)        s = sprintf("%d", t)
        else if (t < 9995)   s = sprintf("%.2fk", t / 1000)
        else if (t < 999500) s = sprintf("%dk", t / 1000 + 0.5)
        else                 s = sprintf("%.2fm", t / 1000000)
        sub(/\.00/, "", s)
        print s
    }'
}

# tmux session of the pane Claude runs in ($TMUX_PANE, not the attached client's session)
tmux_session=""
if [ -n "$TMUX_PANE" ]; then
    tmux_session=$(tmux display-message -p -t "$TMUX_PANE" '#S' 2>/dev/null)
fi

# cwd: <repo-name>/<path-inside-repo> when in git, otherwise ~-collapsed
if [ -n "$cwd" ]; then
    git_root=$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null)
    if [ -n "$git_root" ]; then
        cwd="$(basename "$git_root")${cwd#"$git_root"}"
    else
        case "$cwd" in
            "$HOME"*) cwd="~${cwd#"$HOME"}" ;;
        esac
    fi
fi

parts=""

if [ -n "$tmux_session" ]; then
    parts=$(printf '\033[1;33m[%s]\033[0m' "$tmux_session")
fi

if [ -n "$model" ]; then
    parts="$parts$(printf ' \033[1;34m%s\033[0m' "$model")"
    if [ "$thinking" = "false" ]; then
        parts="$parts$(printf ' \033[2;34m(no thinking)\033[0m')"
    elif [ -n "$effort" ]; then
        parts="$parts$(printf ' \033[2;34m(%s)\033[0m' "$effort")"
    fi
fi

ctx=""
if [ -n "$used_pct" ] && [ -n "$total_tokens" ] && [ -n "$window_size" ]; then
    tok="$(fmt_tokens "$total_tokens")/$(fmt_tokens "$window_size")"

    # Percentage drawn inside the bar. Each cell is a space or a label char;
    # filled cells get a magenta background, empty cells a grey one.
    bar=$(awk -v p="$used_pct" -v w=12 'BEGIN {
        label  = sprintf("%d%%", p + 0.5)
        filled = int(p * w / 100 + 0.5)
        start  = int((w - length(label)) / 2)
        out = ""; cur = ""
        for (i = 0; i < w; i++) {
            ch = (i >= start && i < start + length(label)) ? substr(label, i - start + 1, 1) : " "
            col = (i < filled) ? "\033[1;30;45m" : "\033[0;97;100m"  # black on magenta / white on grey
            if (col != cur) { out = out col; cur = col }
            out = out ch
        }
        printf "%s\033[0m", out
    }')

    ctx=$(printf '%s \033[0;35m%s\033[0m' "$bar" "$tok")
elif [ -n "$used_pct" ]; then
    ctx=$(printf '\033[0;35m%.0f%%\033[0m' "$used_pct")
elif [ -n "$total_tokens" ]; then
    ctx=$(printf '\033[0;35m%s\033[0m' "$(fmt_tokens "$total_tokens")")
fi

# Layout: <left parts>   <cwd centered>   <ctx right-aligned>
# The payload has no terminal width, so ask tmux; without it, fall back to single spaces.
width=""
if [ -n "$TMUX_PANE" ]; then
    width=$(tmux display-message -p -t "$TMUX_PANE" '#{pane_width}' 2>/dev/null)
fi
margin=4 # Claude Code indents the statusline a bit; tweak if it wraps or falls short

esc=$(printf '\033')
visible_len() { printf '%s' "$1" | sed "s/${esc}\[[0-9;]*m//g" | wc -m | tr -d ' '; }
left_len=$(visible_len "$parts")
ctx_len=$(visible_len "$ctx")

pad_cwd=1
pad_ctx=1
if [ -n "$width" ]; then
    avail=$((width - margin))
    cwd_start=$(((avail - ${#cwd}) / 2))
    # Don't let the centered path run into the left side
    [ "$cwd_start" -le "$left_len" ] && cwd_start=$((left_len + 1))
    pad_cwd=$((cwd_start - left_len))
    pad_ctx=$((avail - cwd_start - ${#cwd} - ctx_len))
    [ "$pad_ctx" -lt 1 ] && pad_ctx=1
fi

if [ -n "$cwd" ]; then
    parts="$parts$(printf '%*s' "$pad_cwd" '')$(printf '\033[0;36m%s\033[0m' "$cwd")"
fi

if [ -n "$ctx" ]; then
    parts="$parts$(printf '%*s' "$pad_ctx" '')$ctx"
fi

printf '%s' "$parts"
