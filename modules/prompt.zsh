# Powerlevel10k. Configure with `p10k configure` (writes ~/.p10k.zsh, which is
# linked to config/p10k.zsh in the repo).
[[ $GDAAS_PROMPT == p10k ]] || return 0
(( $+functions[zinit] )) || return 1
zinit ice depth=1
zinit light romkatv/powerlevel10k
[[ -r ~/.p10k.zsh ]] && source ~/.p10k.zsh
return 0
