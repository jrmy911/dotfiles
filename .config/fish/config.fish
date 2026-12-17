set -g fish_greeting

fish_add_path $HOME/.cargo/bin
fish_add_path $HOME/.local/bin
fish_add_path $HOME/go/bin/
fish_add_path $HOME/.pi/agent/bin

# Use the Bitwarden (Flatpak) SSH agent when it's available
set -l bw_sock $HOME/.var/app/com.bitwarden.desktop/data/.bitwarden-ssh-agent.sock
if test -S $bw_sock
    set -gx SSH_AUTH_SOCK $bw_sock
end

starship init fish | source
zoxide init fish | source

test -s ~/.config/envman/load.fish; and source ~/.config/envman/load.fish

