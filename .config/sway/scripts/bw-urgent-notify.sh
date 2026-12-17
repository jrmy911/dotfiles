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
jq --unbuffered -r 'select(.change=="urgent"
                    and .container.window_properties.class=="bitwarden")
                    | "\(.container.urgent) \(.container.id)"' |
while read -r urgent id; do
  if [ "$urgent" = true ]; then
    (
      action=$(notify-send -u critical -a Bitwarden -A focus=Open \
               "SSH key request" "Approve in Bitwarden")
      [ "$action" = focus ] && swaymsg "[con_id=$id] focus" >/dev/null
    ) &
    sleep 0.3   # let the notification arrive first
    # Expand the DMS island so the request is hard to miss
    dms ipc call island notifications >/dev/null 2>&1
  else
    # Approved/handled: collapse the island again
    dms ipc call island close >/dev/null 2>&1
  fi
done
