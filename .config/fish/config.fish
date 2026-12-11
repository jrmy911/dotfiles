# Disable fish's default "Welcome to fish" greeting.
set -g fish_greeting

if status is-interactive
    # Replace Fish's clear-screen binding with an Azure tenant login picker.
    function azure_login_picker_popup
        if set -q TMUX
            command tmux display-popup \
                -E \
                -e PICKER_FZF_HEIGHT=100% \
                -w 80% \
                -h 65% \
                -d '#{pane_current_path}' \
                -T ' Azure tenants ' \
                'fish -c azl'
        else
            set -lx PICKER_FZF_HEIGHT 60%
            azl
        end
        commandline -f repaint
    end
    bind \cl azure_login_picker_popup
end

fish_add_path $HOME/.cargo/bin
fish_add_path $HOME/.local/bin
fish_add_path $HOME/go/bin/

starship init fish | source
zoxide init fish | source

test -s ~/.config/envman/load.fish; and source ~/.config/envman/load.fish

eval "$(keychain add id_ecdsa --eval --quiet)"

# Pi
fish_add_path "/home/fedora/.pi/agent/bin"

# Added by the Hunk installer (https://hunk.dev)
fish_add_path '/home/fedora/.hunk/bin'
