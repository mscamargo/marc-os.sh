#!/bin/sh
# marc-os X session

# VM: force 1920x1080 on the virtio display (no-op elsewhere)
xrandr --output Virtual-1 --mode 1920x1080 2>/dev/null

xsetroot -solid '#282828' -cursor_name left_ptr
xset s off -dpms

slstatus &
exec dwm
