# Apply shell-style word splitting to unquoted parameter expansions.
setopt SH_WORD_SPLIT

# ---------------------------------------------------------------------------
# SSH agent
# ---------------------------------------------------------------------------
_local_agent_socket="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/ssh-agent.socket"
# The managed socket exists only when its user service has created it, so a
# separate systemd user-manager query cannot change this decision.
if [ -S "$_local_agent_socket" ]; then
    export SSH_AUTH_SOCK="$_local_agent_socket"
fi
unset _local_agent_socket

# Load operator-owned environment fragments when present.
if [ -d "$HOME/.local/state/secrets/env" ]; then
    for _secret_file in "$HOME/.local/state/secrets/env"/*(N); do
        [ -f "$_secret_file" ] || continue
        source "$_secret_file"
        unsetopt xtrace verbose 2>/dev/null
    done
    unset _secret_file
fi

# ---------------------------------------------------------------------------
# Autoloaded functions
# Each file in ~/.config/zsh/functions/ becomes a callable function.
# ---------------------------------------------------------------------------
fpath=("$HOME/.config/zsh/functions" $fpath)
if [ -d "$HOME/.config/zsh/functions" ]; then
    for _fn in "$HOME/.config/zsh/functions"/*(N); do
        autoload -Uz "${_fn:t}"
    done
    unset _fn
fi

# ---------------------------------------------------------------------------
# Standard command precedence over oh-my-zsh aliases
# Oh-my-zsh's lib/theme-and-appearance.zsh aliases `ls='ls --color=tty'` on
# Linux. Strip that alias so `ls` resolves to the system executable. Enhanced
# listings remain available explicitly through `lsd`. Oh-my-zsh's git plugin
# aliases `gc='git commit --verbose'`, which hides Gas City's `gc`; strip it
# too.
# ---------------------------------------------------------------------------
unalias ls 2>/dev/null
unalias gc 2>/dev/null

# ---------------------------------------------------------------------------
# Aliases
# ---------------------------------------------------------------------------
[ -f "$HOME/.config/zsh/aliases.zsh" ] && source "$HOME/.config/zsh/aliases.zsh"
[ -f "$HOME/.config/zsh/workstation.zsh" ] && source "$HOME/.config/zsh/workstation.zsh"

# ---------------------------------------------------------------------------
# conf.d hooks (loaded in lexicographic order, fish-style)
# ---------------------------------------------------------------------------
if [ -d "$HOME/.config/zsh/conf.d" ]; then
    for _f in "$HOME/.config/zsh/conf.d"/*.zsh(N); do
        source "$_f"
    done
    unset _f
fi

# Portable word navigation with the standard modified-arrow sequences.
bindkey $'\e[1;3D' backward-word
bindkey $'\e[1;3C' forward-word

# ---------------------------------------------------------------------------
# Auto-lock Bitwarden on shell exit
# ---------------------------------------------------------------------------
__bw_auto_lock_on_exit() {
    if [ -n "${BW_SESSION:-}" ]; then
        bw lock 2>/dev/null
        unset BW_SESSION
    fi
}
trap __bw_auto_lock_on_exit EXIT

# ---------------------------------------------------------------------------
# Host badge
# Every shell names its host in a Kanagawa badge (oldWhite on waveBlue2), so
# shells on different machines in one terminal are told apart.
# ---------------------------------------------------------------------------
PROMPT="%K{#2d4f67}%F{#c8c093} %m %f%k ${PROMPT}"
