function morning
    # At home, go straight over the LAN; elsewhere, fall back to NetBird.
    set -l host arch-pi.netbird.cloud
    if nc -z -w1 192.168.1.174 22 2>/dev/null
        set host 192.168.1.174
    end
    # HostKeyAlias: both addresses are the same Pi, so check them against one known_hosts entry.
    ssh -t -o HostKeyAlias=arch-pi.netbird.cloud -i $HOME/.ssh/jrmy911 jrmy911@$host "PATH=\$HOME/.local/bin:\$PATH morning $argv"
end
