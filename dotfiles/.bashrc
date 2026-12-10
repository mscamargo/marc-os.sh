# marc-os bashrc
[[ $- != *i* ]] && return

# gruvbox colors on the linux console
if [[ $TERM == linux ]]; then
	_c=(282828 ea6962 a9b665 d8a657 7daea3 d3869b 89b482 d4be98
	    665c54 ea6962 a9b665 d8a657 7daea3 d3869b 89b482 d4be98)
	for i in "${!_c[@]}"; do printf '\e]P%X%s' "$i" "${_c[$i]}"; done
	unset _c i
	clear
fi

HISTSIZE=5000
HISTFILESIZE=10000
HISTCONTROL=ignoreboth:erasedups
shopt -s histappend checkwinsize autocd globstar

export EDITOR=nvim VISUAL=nvim PAGER=less MANPAGER='nvim +Man!'

alias ls='ls --color=auto --group-directories-first'
alias ll='ls -lh' la='ls -lAh'
alias grep='grep --color=auto'
alias v='nvim' vim='nvim'
alias mem='free -m'

[[ -r /usr/share/bash-completion/bash_completion ]] && . /usr/share/bash-completion/bash_completion

# prompt: user@host dir (branch) ❯
if [[ -r /usr/share/git/completion/git-prompt.sh ]]; then
	. /usr/share/git/completion/git-prompt.sh
	GIT_PS1_SHOWDIRTYSTATE=1
fi
_prompt() {
	local s=$? branch=""
	declare -F __git_ps1 >/dev/null && branch=$(__git_ps1 ' (%s)')
	local arrow='\[\e[32m\]❯'
	((s)) && arrow='\[\e[31m\]❯'
	PS1="\[\e[34m\]\u\[\e[90m\]@\h \[\e[36m\]\w\[\e[33m\]${branch} ${arrow}\[\e[0m\] "
}
PROMPT_COMMAND=_prompt
