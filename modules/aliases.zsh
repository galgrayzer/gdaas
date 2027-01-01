# General aliases. Tool aliases only when the tool exists.
alias c='clear'
ls --color -d . >/dev/null 2>&1 && alias ls='ls --color'
if (( $+commands[nvim] )); then
  alias vim='nvim' nano='nvim' n='nvim'
fi
(( $+commands[bat] )) && alias cat='bat'
if (( $+commands[eza] )); then
  alias l='eza --icons --group-directories-first --tree --level 1'
  alias lt='eza --icons --group-directories-first --tree'
fi
return 0
