function pi --description 'Pi: in a git repo -> new orb on the homelab; elsewhere -> local Pi'
    # Orb launcher: ~/.pi/agent/extensions/orb/orb  (manage orbs inside Pi with /orbs)
    #   pi                 in a repo with an origin remote -> new orb, attached
    #   pi "do X"          same, with "do X" as the first prompt
    #   pi --local ...     always local Pi
    #   pi -c / --model …  any flag -> local Pi (flags are for local sessions)
    #   pi install|list|…  subcommands -> local Pi
    if test "$argv[1]" = --local
        command pi $argv[2..-1]
        return $status
    end

    if contains -- "$argv[1]" install remove uninstall update list config auth mcp
        command pi $argv
        return $status
    end

    for a in $argv
        if string match -q -- '-*' $a
            command pi $argv
            return $status
        end
    end

    if git rev-parse --is-inside-work-tree >/dev/null 2>&1; and git remote get-url origin >/dev/null 2>&1
        ~/.pi/agent/extensions/orb/orb $argv
        return $status
    end

    command pi $argv
end
