# set vi mode
bindkey -v

# History stuff
HISTFILE="$HOME/.local/share/zsh/history"
HISTSIZE=10000
SAVEHIST=$HISTSIZE

setopt HIST_IGNORE_ALL_DUPS # Delete old recorded entry if new entry is a duplicate.
setopt INC_APPEND_HISTORY   # Write to the history file immediately, not when the shell exits.
setopt SHARE_HISTORY        # Share history between all sessions.

# Use vim keys in tab complete menu:
#bindkey -M menuselect 'h' vi-backward-char
#bindkey -M menuselect 'k' vi-up-line-or-history
#bindkey -M menuselect 'l' vi-forward-char
#bindkey -M menuselect 'j' vi-down-line-or-history
#bindkey -v '^?' backward-delete-char

# Change cursor shape for different vi modes.
function zle-keymap-select {
  if [[ ${KEYMAP} == vicmd ]] ||
    [[ $1 = 'block' ]]; then
    echo -ne '\e[1 q'
  elif [[ ${KEYMAP} == main ]] ||
    [[ ${KEYMAP} == viins ]] ||
    [[ ${KEYMAP} = '' ]] ||
    [[ $1 = 'beam' ]]; then
    echo -ne '\e[5 q'
  fi
}
zle -N zle-keymap-select
echo -ne '\e[5 q'                # Use beam shape cursor on startup.
preexec() { echo -ne '\e[5 q'; } # Use beam shape cursor for each new prompt.

# Edit line in vim with ctrl-e:
autoload edit-command-line
zle -N edit-command-line
bindkey '^e' edit-command-line

source ~/.config/env

# init mac stuff only on mac
if [ "$(uname)" = "Darwin" ]; then
  source "$XDG_CONFIG_HOME/zshrc-mac"
  source "$XDG_CONFIG_HOME/env-mac"
fi

# Source envs so rest of the rc-file has access to extra binaries
source ~/.config/zsh/npm_completion.zsh

# init different cli tools
source <(fzf --zsh)
eval "$(zoxide init zsh --cmd cd)"
eval "$(oh-my-posh init zsh --config ~/.config/ohmyposh/prompt.yml)"
eval "$(op completion zsh)"
eval "$(docker completion zsh)"
eval "$(mise activate zsh)"

# Source functions and aliases after everything else so defaults from inits don't override these
source ~/.config/aliasrc
source ~/.config/funcrc

fpath+=("$HOME/.local/share/zsh/site-functions")
# completions for mise-installed tools, written by misecompsync
fpath+=("${XDG_DATA_HOME:-$HOME/.local/share}/mise-completions/zsh")

which pnpm &>/dev/null && eval "$(pnpm completion zsh)"
# Start tmux (only for interactive shells, not inside Rex)
if [ -z "$TMUX" ] && [[ -o interactive ]] && [ "$TERM_PROGRAM" != "rex" ]; then
  SESSION_CWD=${HOME}

  if GIT_PROJECT_ROOT=$(git rev-parse --show-toplevel 2>/dev/null); then
    SESSION_NAME="$(basename \"$GIT_PROJECT_ROOT\" | sed 's/[^[:alnum:]-]//g')"
  elif [ -n "$SSH_CONNECTION" ]; then
    SESSION_NAME="${USER}@${HOST}"
    SESSION_CWD=$(pwd)
  else
    SESSION_NAME="main"
  fi

  tmux new-session -A -s "$SESSION_NAME" -c $SESSION_CWD
fi

# compinit after everything else is setup
autoload -Uz compinit
compinit
_comp_options+=(globdots)


# bun completions
[ -s "/Users/juuso.elo-rauta/.bun/_bun" ] && source "/Users/juuso.elo-rauta/.bun/_bun"
