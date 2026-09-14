# /etc/skel/.bashrc
#
# This file is sourced by all *interactive* bash shells on startup,
# including some apparently interactive shells such as scp and rcp
# that can't tolerate any output.  So make sure this doesn't display
# anything or bad things will happen !


# Test for an interactive shell.  There is no need to set anything
# past this point for scp and rcp, and it's important to refrain from
# outputting anything in those cases.
if [[ $- != *i* ]] ; then
	# Shell is non-interactive.  Be done now!
	return
fi


export PATH="/home/wyatt/.local/bin:$PATH"

# ripgrep / fd as the interactive defaults
alias grep='rg'
alias find='fd'

# zoxide: smarter cd. `z foo` jumps to the best match for foo.
eval "$(zoxide init bash)"
# optional: make cd itself do the learning
eval "$(zoxide init --cmd cd bash)"

# fzf keybindings: Ctrl+R history, Ctrl+T files, Alt+C cd
eval "$(fzf --bash)"

# fzf uses fd instead of find for its file walk
export FZF_DEFAULT_COMMAND='fd --type f --hidden --exclude .git'
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"

bind '"\e[A": history-search-backward'   # up-arrow searches history by prefix
bind '"\e[B": history-search-forward'
shopt -s autocd cdspell dirspell globstar checkwinsize histappend
HISTSIZE=100000 HISTFILESIZE=200000
HISTCONTROL=ignoreboth:erasedups

alias cat='bat --paging=never'
alias ls='eza'

export EDITOR=vim
export VISUAL=vim

[ -f ~/.secrets ] && . ~/.secrets
