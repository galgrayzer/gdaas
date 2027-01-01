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
  emulate -L zsh
  [[ -r $ZINIT_HOME/zinit.zsh ]] && return 0
  [[ ${GDAAS_OFFLINE:-0} == 1 ]] && return 1
  mkdir -p -- ${ZINIT_HOME:h}
  git clone --quiet --depth 1 ${GDAAS_ZINIT_REPO:-https://github.com/zdharma-continuum/zinit.git} $ZINIT_HOME
}

# gdaas::zinit_pin — check zinit out at GDAAS_ZINIT_REF (lib/versions.zsh),
# fetching that commit when the clone lacks it. Not on every shell start: the
# installer, bundle and update call it through gdaas::zinit_fetch_all.
gdaas::zinit_pin() {
  gdaas::require versions || return 1
  local ref=${GDAAS_ZINIT_REF:-}
  [[ -n $ref ]] || return 0
  [[ $(git -C $ZINIT_HOME rev-parse HEAD 2>/dev/null) == $ref ]] && return 0
  if ! git -C $ZINIT_HOME cat-file -e "$ref^{commit}" 2>/dev/null; then
    [[ ${GDAAS_OFFLINE:-0} == 1 ]] && return 1
    git -C $ZINIT_HOME fetch --quiet --depth 1 origin $ref || return 1
  fi
  git -C $ZINIT_HOME -c advice.detachedHead=false checkout --quiet $ref
}

# gdaas::zinit_fetch_all — download zinit, every plugin and every OMZ snippet
# (all distros) so a later shell, or an air-gapped machine, needs no network.
# Each download runs in its own subshell: installing a plugin's completions
# makes zinit run compinit, and a second compinit in the same shell dies on
# zsh-completions' _cmake entries (".zinit-forget-completion: not an
# identifier"), which aborts a non-interactive shell.
gdaas::zinit_fetch_all() {
  gdaas::zinit_ensure || return 1
  gdaas::zinit_pin || return 1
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
