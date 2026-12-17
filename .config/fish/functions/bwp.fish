function bwp --description "Fuzzy-pick a Bitwarden login and copy its password"
    bwu; or return
    set -l id (bw list items --nointeraction | jq -r '.[] | select(.type==1) | "\(.id)\t\(.name)\t\(.login.username // "")"' |
        fzf --with-nth=2,3 --delimiter=\t | cut -f1)
    test -n "$id"; or return
    bw get password $id --nointeraction | fish_clipboard_copy
    echo "Copied. Clearing clipboard in 30s"
    fish -c "sleep 30; echo -n '' | fish_clipboard_copy" &; disown
end
