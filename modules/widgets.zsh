# Plugins that wrap zle widgets. fzf-tab needs compinit first; syntax
# highlighting must be last.
(( $+functions[zinit] )) || return 1
(( $+commands[fzf] )) && zinit light Aloxaf/fzf-tab
zinit light zsh-users/zsh-autosuggestions
zinit light zsh-users/zsh-syntax-highlighting

return 0
