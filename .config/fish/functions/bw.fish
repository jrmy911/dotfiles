function bw --wraps='flatpak run --command=bw com.bitwarden.desktop' --description 'alias bw=flatpak run --command=bw com.bitwarden.desktop'
    flatpak run --command=bw com.bitwarden.desktop $argv
end
