set -l fish_conf_dir (status dirname)

source $fish_conf_dir/env.fish

if status is-interactive
    # vi mode + cursor shape per mode (the current config.fish stub)
    set fish_cursor_default block
    set fish_cursor_insert line
    set fish_cursor_replace_one underscore
    set fish_cursor_replace underscore
    set -g fish_key_bindings fish_vi_key_bindings

    # Edit line in $EDITOR with ctrl-e
    function fish_user_key_bindings
        bind -M insert ctrl-e edit_command_buffer
        bind -M default ctrl-e edit_command_buffer
    end

    # fish prints [I]/[N] before the prompt in vi mode; zsh shows nothing
    function fish_mode_prompt
    end

    # init different cli tools
    fzf --fish | source
    zoxide init fish | source
    mise activate fish | source

    # completions for mise-installed tools, written by misecompsync
    set -ga fish_complete_path $XDG_DATA_HOME/mise-completions/fish

    # Source functions and aliases after everything else so defaults from inits don't override these
    source $fish_conf_dir/aliasrc.fish
    source $fish_conf_dir/funcrc.fish

    # Start tmux (not inside tmux, not inside Rex)
    if not set -q TMUX; and test "$TERM_PROGRAM" != rex
        set -l session_cwd $HOME
        set -l session_name main

        if set -l git_project_root (git rev-parse --show-toplevel 2>/dev/null)
            set session_name (path basename $git_project_root | string replace -ra '[^[:alnum:]-]' '')
        else if set -q SSH_CONNECTION
            set session_name "$USER@$hostname"
            set session_cwd $PWD
        end

        tmux new-session -A -s $session_name -c $session_cwd
    end
end
