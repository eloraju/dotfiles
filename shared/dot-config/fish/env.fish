set -gx LOCAL_BIN $HOME/.local/bin
set -gx USER_BIN $HOME/.bin

# XDG DIRS
set -gx XDG_CONFIG_HOME $HOME/.config
set -gx XDG_CACHE_HOME $HOME/.local/cache
set -gx XDG_DATA_HOME $HOME/.local/share

# GnuPG
set -gx GNUPGHOME $XDG_DATA_HOME/gnupg

# nvim as editor
set -gx VISUAL nvim
set -gx EDITOR $VISUAL
set -gx SUDO_EDITOR $VISUAL

# nvim as man pager; MANWIDTH stops man/groff from hard-wrapping the page
set -gx MANWIDTH 999
set -gx MANPAGER "nvim +Man!"

fish_add_path -g $LOCAL_BIN $USER_BIN
