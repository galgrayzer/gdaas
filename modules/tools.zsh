# Shell integrations for installed tools.
# fzf's script is all zle widgets, and it restores `zle` among its saved options,
# which prints "can't change option: zle" in a shell without a terminal.
[[ -o zle ]] && (( $+commands[fzf] )) && source <(fzf --zsh 2>/dev/null)
(( $+commands[zoxide] )) && eval "$(zoxide init --cmd cd zsh)"
return 0
