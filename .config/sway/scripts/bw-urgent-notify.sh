#!/bin/sh
# Notify via DMS when the Bitwarden window asks for attention (e.g. SSH approval).
# Clicking "Open" focuses the Bitwarden window.

# Stop a previous instance (sway runs this again on every reload)
pidfile="${XDG_RUNTIME_DIR:-/tmp}/bw-urgent-notify.pid"
if [ -f "$pidfile" ]; then
  old=$(cat "$pidfile")
  pkill -P "$old" 2>/dev/null
  kill "$old" 2>/dev/null
fi
echo $$ > "$pidfile"

swaymsg -t subscribe -m '["window"]' |
jq --unbuffered -r 'select(.change=="urgent" and .container.urgent
                    and (.container.window_properties.class=="bitwarden"))
                    | .container.id' |
while read -r id; do
  (
    action=$(notify-send -u critical -a Bitwarden -A focus=Open \
             "SSH key request" "Approve in Bitwarden")
    [ "$action" = focus ] && swaymsg "[con_id=$id] focus" >/dev/null
  ) &
done
