# Renders the bobthefish-style git block for Starship's [custom.git_block].
# Input: `git status --porcelain=v2 --branch --show-stash`
# Block colour (Dracula): green = clean, red = uncommitted changes,
# yellow = only staged changes. Untracked files alone keep it green.
# Flags: * dirty  ~ staged  $ stash  … untracked  +n ahead  -n behind  ! conflict

function rgb(c) { return c == "green" ? "80;250;123" : c == "red" ? "255;85;85" : "241;250;140" }

/^# branch\.oid / { sha = ($3 == "(initial)") ? "" : substr($3, 1, 7); next }
/^# branch\.head / { head = $3; next }
/^# branch\.ab /   { ahead = substr($3, 2) + 0; behind = substr($4, 2) + 0; next }
/^# stash /        { stash = 1; next }
/^[12] / {
    if (substr($2, 1, 1) != ".") staged = 1
    if (substr($2, 2, 1) != ".") dirty = 1
    next
}
/^u / { conflict = 1; dirty = 1; next }
/^\? / { untracked = 1; next }

END {
    colour = dirty ? "red" : staged ? "yellow" : "green"
    bg = rgb(colour)

    label = (head == "(detached)") ? "➦ " sha : " " head (sha != "" ? " " sha : "")

    flags = (conflict ? "!" : "") (dirty ? "*" : "") (staged ? "~" : "") (stash ? "$" : "") (untracked ? "…" : "")
    if (ahead && behind) flags = flags "±"
    else if (ahead)      flags = flags "+" ahead
    else if (behind)     flags = flags "-" behind
    if (flags != "") flags = " " flags

    E = "\033["
    out = E "38;2;68;71;90;48;2;" bg "m"         # grey path → block arrow
    out = out E "38;2;40;42;54m " label             # branch + sha, dark text
    out = out E "1m" flags " " E "0m"               # bold flags, end of block
    out = out E "38;2;" bg "m" E "0m"           # block → terminal arrow
    printf "%s", out
}
