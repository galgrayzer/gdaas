# zinit, plus extra completion definitions (must come before compinit).
gdaas::zinit_ensure || return 1
(( $+functions[zinit] )) || source $ZINIT_HOME/zinit.zsh
zinit ice blockf
zinit light zsh-users/zsh-completions

return 0
