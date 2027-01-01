gdaas::require link links tools versions fetch zinit install

update::self() {
  if [[ -n $(git -C $GDAAS_ROOT status --porcelain 2>/dev/null) ]]; then
    ui::step warn repo '' "local changes in ${GDAAS_ROOT/#$HOME/~}; not pulling"; return 0
  fi
  if ui::spin "repo (git pull)" git -C $GDAAS_ROOT pull --ff-only --quiet; then
    ui::step ok repo '' "$(git -C $GDAAS_ROOT log -1 --format='%h %s')"
  else
    ui::step fail repo '' "git pull failed, see $GDAAS_LOG"; return 1
  fi
}

update::plugins() {
  local st=0
  ui::spin "zsh plugins" zsh -fc "GDAAS_ROOT=${(q)GDAAS_ROOT}; source \$GDAAS_ROOT/lib/core.zsh; source \$GDAAS_ROOT/lib/zinit.zsh; gdaas::zinit_ensure && gdaas::zinit_pin && source \$ZINIT_HOME/zinit.zsh && zinit update --all --quiet" || st=$?
  if (( st )); then ui::step fail "zsh plugins" '' "see $GDAAS_LOG"; return 1; fi
  ui::step ok "zsh plugins" '' "updated"
}

cmd::update() { # [--self] [--plugins] [--tools]
  local -a what=()
  local a
  for a in "$@"; do
    case $a in
      --self|--plugins|--tools) what+=${a#--} ;;
      *) ui::error "unknown option: $a"; return 2 ;;
    esac
  done
  (( $#what )) || what=(self plugins)
  # The offline marker (from a bundle install) makes bin/gdaas export
  # GDAAS_OFFLINE=1, so check the network itself; once it answers, leave
  # offline mode before any step runs (the nested `gdaas install` re-reads it).
  if [[ -e $GDAAS_STATE/offline ]] && GDAAS_OFFLINE=0 gdaas::online; then
    unset GDAAS_OFFLINE
    rm -f -- $GDAAS_STATE/offline
  fi
  if ! gdaas::online; then ui::error "offline: 'gdaas update' needs the internet"; return 1; fi
  : >| $GDAAS_LOG
  ui::box "GDaaS · update" "${(j:, :)what}"
  integer fails=0
  if (( ${what[(Ie)self]} )); then update::self || (( fails++ )); fi
  if (( ${what[(Ie)plugins]} )); then update::plugins || (( fails++ )); fi
  if (( ${what[(Ie)tools]} )); then
    if zsh $GDAAS_ROOT/scripts/pin-versions.zsh; then
      ui::info "lib/versions.zsh changed; commit it so other machines get the new versions"
    else
      (( fails++ ))
    fi
  fi
  print
  # Re-run the installer so new pins, links and plugins apply.
  zsh $GDAAS_ROOT/bin/gdaas install || (( fails++ ))
  (( fails == 0 ))
}
