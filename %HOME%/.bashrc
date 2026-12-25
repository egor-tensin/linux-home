# Copyright (c) 2018 Egor Tensin <egor@tensin.name>
# This file is part of the "linux-home" project.
# For details, see https://github.com/egor-tensin/linux-home
# Distributed under the MIT License.

case "$-" in
    *i*) ;;
      *) return ;;
esac

# Tango:
#PS1="\[\e[1;32m\]\h\[\e[m\] \[\e[1;34m\]\W\[\e[m\] # \[$(tput sgr0)\]"
# Solarized (light):
PS1="\[\e[1;35m\]\h\[\e[m\] \[\e[1;36m\]\W\[\e[m\] # \[$(tput sgr0)\]"

# -----------------------------------------------------------------------------
# Command history
# -----------------------------------------------------------------------------

# `echo "!)"` doesn't work otherwise (namely, in third-party scripts):
set +o histexpand

export HISTCONTROL=ignoredups
export HISTFILESIZE=20000
export HISTSIZE=20000

shopt -s histappend

# -----------------------------------------------------------------------------
# Includes
# -----------------------------------------------------------------------------

_bash_func_prelude() {
    set -o errexit -o nounset -o pipefail
    shopt -s inherit_errexit 2> /dev/null || true
    shopt -s lastpipe
}

_bash_includes() {
    local -a files=(
        file
        text
        arch
        cxx
        distr
        git
        net
        path
    )
    local file
    for file in ${files[@]+"${files[@]}"}; do
        [ -r "$HOME/.bash_utils/$file.sh" ] && source "$HOME/.bash_utils/$file.sh"
    done
}

_bash_includes

[ -r "$HOME/.bashrc_local" ] && source "$HOME/.bashrc_local"

# -----------------------------------------------------------------------------
# Shell options
# -----------------------------------------------------------------------------

# Too many third-party scripts stop working w/ nounset enabled :-(
#set -o nounset
set -o pipefail

shopt -s autocd

shopt -s dotglob
shopt -s nocaseglob
shopt -s nullglob

complete -r

# I'm sick and tired of third-party scripts breaking b/c of a random shell
# option I use (configure scripts in particular), so I'm commenting this out.
#export SHELLOPTS
#export BASHOPTS

# I've bumped into this on Linux Mint: Ctrl+S causes my terminal to freeze
# completely (Ctrl+Q is a temporary escape, stty is the cure).
command -v stty > /dev/null 2>&1 \
    && stty -ixon

# -----------------------------------------------------------------------------
# Aliases
# -----------------------------------------------------------------------------

alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'

# Make aliases work with sudo:
alias sudo='sudo '

alias df='df --human-readable'
alias du='du --human-readable'
alias free='free --human'

alias egrep='egrep --color=auto'
alias fgrep='fgrep --color=auto'
alias grep='grep --color=auto'

# LC_COLLATE=C so that the output is sorted for normal people (i.e. dotfiles
# are at the start instead of somewhere in the middle).
alias ls='LC_COLLATE=C ls --almost-all -l --human-readable --color=auto --group-directories-first'
alias dir='ls --format=vertical'

alias less='less --ignore-case --line-numbers --RAW-CONTROL-CHARS'
alias tree='tree -a'

alias sed='sed --follow-symlinks'

# Use in a pipeline:
#     command | copy
if command -v pbcopy &> /dev/null; then
    # MacOS
    alias copy=pbcopy
elif command -v wl-copy &> /dev/null; then
    alias copy=wl-copy
elif command -v xclip &> /dev/null; then
    alias copy='xclip -sel clip'
fi

# Make sure ssh-copy-id copies public keys along with their comments.
alias ssh-copy-id='ssh-copy-id -i'

# Shut GDB up:
alias gdb='gdb -q'
alias coredumpctl='coredumpctl --debugger-arguments="-q"'

# Group by 1 byte only with xxd:
alias xxd='xxd -groupsize 1'

# -----------------------------------------------------------------------------
# GnuPG
# -----------------------------------------------------------------------------

# This doc says that "you should always add the following lines to your
# .bashrc":
#
#     https://www.gnupg.org/documentation/manuals/gnupg/Invoking-GPG_002dAGENT.html
#
# Otherwise, GPG signing in git often doesn't work (for example, over a SSH
# connection): https://stackoverflow.com/a/54809060/514684
GPG_TTY="$( tty )"
export GPG_TTY

# -----------------------------------------------------------------------------
# nnn
# -----------------------------------------------------------------------------

_bash_inside_nnn() {
    [ -n "$NNNLVL" ] && [ "${NNNLVL:-0}" -ge 1 ]
}

# nnn: print selected paths.
alias ncp="cat ${NNN_SEL:-${XDG_CONFIG_HOME:-$HOME/.config}/nnn/.selection} | tr '\0' '\n'"

# nnn: like quitcd.bash_zsh, but better.
n() {
    _bash_inside_nnn && exit

    export NNN_TMPFILE="${XDG_CONFIG_HOME:-$HOME/.config}/nnn/.lastd"

    /usr/bin/nnn "$@"

    if [ -f "$NNN_TMPFILE" ]; then
        . "$NNN_TMPFILE"
        rm -f -- "$NNN_TMPFILE" > /dev/null
    fi
}

nnn() {
    n "$@"
}

# -----------------------------------------------------------------------------
# tmux
# -----------------------------------------------------------------------------

_bash_remote_terminal() {
    test -n "$SSH_CONNECTION"
}

_bash_local_terminal() {
    ! _bash_remote_terminal
}

_bash_multiplexed() {
    test -n "$STY" -o -n "$TMUX"
}

if _bash_multiplexed && ! _bash_inside_nnn && _bash_local_terminal; then
    # Launch nnn automatically in tmux, except when I'm inside a ssh session.
    # `which` instead of the normal `command -v` here because we need the
    # actual external executable, not the function defined above.
    which nnn &> /dev/null && exec nnn
fi

# tmux: start automatically.
# https://unix.stackexchange.com/a/113768
if _bash_multiplexed; then
    # Skip, we're already running a multiplexer.
    true
elif command -v tmux &> /dev/null; then
    # On a remote terminal, always connect to the same session; on a local
    # terminal, create a new one every time a new terminal is opened.
    if _bash_remote_terminal; then
        exec tmux new -A -s main
    elif _bash_local_terminal; then
        exec tmux new
    fi
fi

# Disable Alt+N shortcuts, which I use in tmux:
# https://superuser.com/a/770902
for i in "-" {0..9}; do bind -r "\e$i"; done
