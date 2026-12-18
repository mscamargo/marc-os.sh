#!/bin/sh
# marc-os X session

# VM: start at 1920x1080 on the virtio display (no-op elsewhere); spice-vdagent
# then resizes it to the viewer window and shares the clipboard with the host
xrandr --output Virtual-1 --mode 1920x1080 2>/dev/null
command -v spice-vdagent >/dev/null && spice-vdagent

xsetroot -solid '#282828' -cursor_name left_ptr
xset s off -dpms

slstatus &
exec dwm
