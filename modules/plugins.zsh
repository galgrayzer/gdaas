# zinit, plus extra completion definitions (must come before compinit).
# Shell start never clones zinit: zinit and the plugins come from `gdaas install`
# (the first interactive shell runs it before this module). Without zinit this
# module fails, and the startup warning points to `gdaas doctor`.
[[ -r $ZINIT_HOME/zinit.zsh ]] || return 1
(( $+functions[zinit] )) || source $ZINIT_HOME/zinit.zsh
zinit ice blockf
zinit light zsh-users/zsh-completions

return 0
