# Shell integrations for installed tools.
(( $+commands[fzf] )) && source <(fzf --zsh 2>/dev/null)
(( $+commands[zoxide] )) && eval "$(zoxide init --cmd cd zsh)"
return 0
