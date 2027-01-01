# Powerlevel10k. Configure with `p10k configure` (writes ~/.p10k.zsh, which is
# linked to config/p10k.zsh in the repo).
[[ $GDAAS_PROMPT == p10k ]] || return 0
(( $+functions[zinit] )) || return 1
zinit ice depth=1
zinit light romkatv/powerlevel10k
[[ -r ~/.p10k.zsh ]] && source ~/.p10k.zsh
# Offline without gitstatusd, p10k would try to download it at the first prompt
# and print an error in every shell: use its slower built-in git status instead.
# (After ~/.p10k.zsh, which unsets POWERLEVEL9K_*.)
if [[ ${GDAAS_OFFLINE:-0} == 1 ]]; then
  () { (( $# )) || typeset -g POWERLEVEL9K_DISABLE_GITSTATUS=true } \
    ${ZINIT[PLUGINS_DIR]:-${ZINIT_HOME:h}/plugins}/romkatv---powerlevel10k/gitstatus/usrbin/gitstatusd*(N) \
    ${GITSTATUS_CACHE_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/gitstatus}/gitstatusd*(N)
fi
return 0
