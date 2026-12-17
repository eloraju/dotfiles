function cd --wraps=__zoxide_z
    __zoxide_z $argv; and ll

    if set -q TMUX
        __tmux_utils git_branch
    end
end

function reload-config
    source ~/.config/fish/config.fish
end

function reload-funcs
    source ~/.config/fish/funcrc.fish
end
