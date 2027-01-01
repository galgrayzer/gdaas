# First-shell install: runs `gdaas install` once per machine, only in an
# interactive terminal, never in scripts, `ssh host cmd` or CI.

gdaas::should_auto_install() {
  emulate -L zsh
  [[ ${GDAAS_AUTO_INSTALL:-1} == 1 ]] || return 1
  [[ -e $GDAAS_STATE/installed || -e $GDAAS_STATE/auto-install-done ]] && return 1
  [[ -o interactive && -t 0 && -t 1 ]]
}

gdaas::auto_install() {
  emulate -L zsh
  gdaas::should_auto_install || return 0
  mkdir -p -- $GDAAS_STATE 2>/dev/null || return 0
  { : >| $GDAAS_STATE/auto-install-done } 2>/dev/null || return 0
  if ! gdaas::online; then
    print -ru2 -- "gdaas: offline, so the first-time install was skipped."
    print -ru2 -- "       Air-gapped? Run 'gdaas install --from <bundle>'. Otherwise run 'gdaas install' once online."
    return 0
  fi
  print -r -- "gdaas: first run on this machine, installing (once; later use 'gdaas install')"
  zsh $GDAAS_ROOT/bin/gdaas install
  print -r -- "gdaas: run 'gdaas doctor' any time to check this machine"
  return 0
}
