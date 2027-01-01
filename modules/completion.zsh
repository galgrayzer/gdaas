# Completion: styles, one compinit (full check at most once a day), then replay
# the compdef calls zinit captured while loading plugins.
(( $+functions[zinit] )) || return 1
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' menu no
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'ls --color $realpath'
zstyle ':fzf-tab:complete:__zoxide_z:*' fzf-preview 'ls --color $realpath'
fpath=($GDAAS_ROOT/completions ${fpath:#$GDAAS_ROOT/completions})
autoload -Uz compinit
if () { setopt local_options extended_glob; [[ -n $1(#qN.mh-24) ]] } ${ZDOTDIR:-$HOME}/.zcompdump; then
  compinit -C -i
else
  compinit -i
fi
zinit cdreplay -q
# compinit -C reuses a dump that may predate _gdaas; register it directly.
compdef _gdaas gdaas

return 0
