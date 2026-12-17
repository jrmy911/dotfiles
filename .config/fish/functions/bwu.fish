function bwu --description "Unlock Bitwarden for this shell"
    if test -n "$BW_SESSION"; and bw unlock --check --nointeraction >/dev/null 2>&1
        return 0
    end
    read -s -P "Bitwarden master password: " -l pw; or return 1
    # Pass the password via an env var only to this one bw call (works through flatpak)
    set -l key (env BWU_PW=$pw flatpak run --command=bw com.bitwarden.desktop unlock --raw --nointeraction --passwordenv BWU_PW 2>/dev/null)
    set -e pw
    if test -z "$key"
        echo "bwu: unlock failed" >&2
        return 1
    end
    set -gx BW_SESSION $key
    bw sync --nointeraction >/dev/null
end
