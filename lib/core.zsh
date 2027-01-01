# Standard locations and the library loader. GDAAS_ROOT must be set first.
typeset -g GDAAS_CONFIG_DIR=${XDG_CONFIG_HOME:-$HOME/.config}/gdaas
typeset -g GDAAS_STATE=${XDG_STATE_HOME:-$HOME/.local/state}/gdaas
typeset -g GDAAS_CACHE=${GDAAS_CACHE:-${XDG_CACHE_HOME:-$HOME/.cache}/gdaas}
typeset -g GDAAS_BIN=$HOME/.local/bin
typeset -g GDAAS_TOOLS_DIR=${XDG_DATA_HOME:-$HOME/.local/share}/gdaas/tools
typeset -g GDAAS_FONT_DIR=${XDG_DATA_HOME:-$HOME/.local/share}/fonts/JetBrainsMonoNerd
typeset -g GDAAS_LOG=$GDAAS_STATE/last.log
typeset -g ZINIT_HOME=${XDG_DATA_HOME:-$HOME/.local/share}/zinit/zinit.git
typeset -gA GDAAS_LOADED

gdaas::require() { # <lib...> — source lib/<name>.zsh once each
  local n
  for n in "$@"; do
    [[ -n ${GDAAS_LOADED[$n]:-} ]] && continue
    source $GDAAS_ROOT/lib/$n.zsh || return 1
    GDAAS_LOADED[$n]=1
  done
}
