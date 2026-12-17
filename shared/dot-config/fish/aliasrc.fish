# fish version of ~/.config/aliasrc
# Same as the original except for the ssh alias.

alias ls="eza"
alias la="eza -la --group-directories-first --git"
alias ll="eza -l --group-directories-first --git"
alias lt="eza -l --tree --git"
alias lta="eza -la --tree --git-ignore --git"

# `command` is needed here: a fish alias is a function, so a plain `ssh` in the
# body would call the alias itself and recurse.
alias ssh="TERM=xterm-256color command ssh"

# You never know what you might type
alias v="nvim"
alias vi="nvim"
alias vim="nvim"

alias pv='NVIM_APPNAME="newvim" nvim'

alias vimdiff="nvim -d"
alias vd="nvim -d"

### Git stuff
# should check out git aliases as well
alias gil="git pull"
alias gip="git push"
alias gco="git checkout"
alias gs="git switch"
alias gsl="git log --abbrev-commit --oneline"
alias gl="git log"
alias gnb="git checkout -b"
alias gam="git commit -am"
alias gm="git commit -m"
alias gst="git status"

alias ..="cd .."
alias ...="cd ../.."
alias ....="cd ../../.."
