#!/bin/bash
set -euo pipefail
export LC_ALL=C

# Exercise the WSLg XWayland server as the default non-root user.
test "$(id -u)" = 1000
test -S /mnt/wslg/.X11-unix/X0
test -S /tmp/.X11-unix/X0
test -S "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY"
xdpyinfo | grep -E '^name of display|^dimensions:|^vendor string:'

title="Astra-WSLg-$$"
xmessage -title "$title" -geometry 280x100+10+10 "WSLg on Astra Linux $(cat /etc/astra_version)" &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT

for attempt in {1..30}; do
    if xwininfo -name "$title" 2>/dev/null | grep -q 'Map State: IsViewable'; then
        xwd -silent -name "$title" | wc -c | awk '{print "WSLg window capture:", $1, "bytes"; exit ($1 < 280 * 100)}'
        exit 0
    fi
    sleep 0.5
done
echo "WSLg did not display the test window" >&2
exit 1
