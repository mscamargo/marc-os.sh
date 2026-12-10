#!/usr/bin/env bash
# Type text into the VM as key presses (US layout). "\n" in the text = Enter.
#   vm/type.sh 'free -m\n'
#   vm/type.sh --key KEY_LEFTMETA KEY_ENTER     # one key combo
set -euo pipefail
export LIBVIRT_DEFAULT_URI=qemu:///session
VM=${VM:-marc-os}
if [[ ${1:-} == --key ]]; then shift; virsh send-key "$VM" "$@" >/dev/null; exit; fi

declare -A K=(
	[' ']=SPACE ['-']=MINUS ['=']=EQUAL ['[']=LEFTBRACE [']']=RIGHTBRACE
	[';']=SEMICOLON ["'"]=APOSTROPHE ['`']=GRAVE ['\']=BACKSLASH [',']=COMMA
	['.']=DOT ['/']=SLASH
)
declare -A S=(
	['_']=MINUS ['+']=EQUAL ['{']=LEFTBRACE ['}']=RIGHTBRACE [':']=SEMICOLON
	['"']=APOSTROPHE ['~']=GRAVE ['|']=BACKSLASH ['<']=COMMA ['>']=DOT ['?']=SLASH
	['!']=1 ['@']=2 ['#']=3 ['$']=4 ['%']=5 ['^']=6 ['&']=7 ['*']=8 ['(']=9 [')']=0
)
text=$(printf '%b.' "$1"); text=${text%.}  # keep trailing newlines
for ((i = 0; i < ${#text}; i++)); do
	c=${text:i:1}
	if [[ $c == $'\n' ]]; then keys=(KEY_ENTER)
	elif [[ $c =~ [a-z0-9] ]]; then keys=("KEY_${c^^}")
	elif [[ $c =~ [A-Z] ]]; then keys=(KEY_LEFTSHIFT "KEY_$c")
	elif [[ -n ${K[$c]:-} ]]; then keys=("KEY_${K[$c]}")
	elif [[ -n ${S[$c]:-} ]]; then keys=(KEY_LEFTSHIFT "KEY_${S[$c]}")
	else echo "type.sh: cannot type '$c'" >&2; exit 1; fi
	virsh send-key "$VM" "${keys[@]}" >/dev/null
	sleep 0.04  # keys sent back to back can arrive out of order
done
