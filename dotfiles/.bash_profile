# marc-os: load bashrc, then start X on tty1 (quitting dwm logs you out)
[[ -f ~/.bashrc ]] && . ~/.bashrc

if [[ -z $DISPLAY && $XDG_VTNR -eq 1 ]]; then
	exec startx
fi
