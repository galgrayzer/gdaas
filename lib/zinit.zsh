# zinit bootstrap shared by the shell modules and the installer.
typeset -ga GDAAS_ZINIT_PLUGINS=(
  romkatv/powerlevel10k
  zsh-users/zsh-completions
  Aloxaf/fzf-tab
  zsh-users/zsh-autosuggestions
  zsh-users/zsh-syntax-highlighting
)

# gdaas::zinit_ensure — clone zinit if it is missing (not when offline).
gdaas::zinit_ensure() {
  [[ -r $ZINIT_HOME/zinit.zsh ]] && return 0
  [[ ${GDAAS_OFFLINE:-0} == 1 ]] && return 1
  mkdir -p -- ${ZINIT_HOME:h}
  git clone --quiet --depth 1 https://github.com/zdharma-continuum/zinit.git $ZINIT_HOME
}

# gdaas::zinit_fetch_all — download zinit, every plugin and every OMZ snippet
# (all distros) so a later shell, or an air-gapped machine, needs no network.
# Each download runs in its own subshell: installing a plugin's completions
# makes zinit run compinit, and a second compinit in the same shell dies on
# zsh-completions' _cmake entries (".zinit-forget-completion: not an
# identifier"), which aborts a non-interactive shell.
gdaas::zinit_fetch_all() {
  gdaas::zinit_ensure || return 1
  (( $+functions[zinit] )) || source $ZINIT_HOME/zinit.zsh || return 1
  local p
  for p in $GDAAS_ZINIT_PLUGINS; do
    ( zinit light $p ) || return 1
  done
  ( zinit snippet OMZL::git.zsh ) || return 1
  for p in $GDAAS_OMZ_PLUGINS; do
    ( zinit snippet OMZP::$p ) || return 1
  done
}
