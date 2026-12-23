# dump runs on this machine, because only the work laptop can reach Work IQ. It is maintained on the
# server, so get the newest version first. Without a connection you keep using the last one.
function dump --description 'Turn mail, calls or thoughts into Todoist tasks'
    set -l copy $HOME/.cache/dump/dump
    mkdir -p $HOME/.cache/dump
    if scp -q -o ConnectTimeout=3 -i $HOME/.ssh/jrmy911 jrmy911@arch-pi.netbird.cloud:.local/bin/dump $copy.new </dev/null 2>/dev/null
        mv $copy.new $copy
    else
        echo "dump: the server can't be reached, so this may be an older version" >&2
    end
    if test -f $copy
        bash $copy $argv
    else
        command dump $argv
    end
end
