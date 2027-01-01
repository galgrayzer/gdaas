gdaas::require link links tools versions

cmd::doctor() {
  local t n bin where st os=$(gdaas::os)
  integer problems=0 ms
  local -a rows
  ui::box "GDaaS · doctor" "$(gdaas::target) · $(gdaas::pkg_manager) · ${GDAAS_ROOT/#$HOME/~}"

  rows=($'tool\tpinned\tstatus\tpath')
  for t in ${GDAAS_TOOLS:|GDAAS_SKIP_TOOLS}; do
    bin=${GDAAS_TOOL[${t}:bin]}; where=${commands[$bin]:-}
    if [[ -z $where ]]; then
      st='✗ missing'; (( problems++ ))
    elif [[ $os == linux ]] && ! tools::is_current $t; then
      st='⚠ not the pinned version'; (( problems++ ))
    else
      st='✓ ok'
    fi
    rows+=("$t"$'\t'"$( [[ $os == darwin ]] && print brew || print ${GDAAS_VERSION[$t]:-?} )"$'\t'"$st"$'\t'"${where/#$HOME/~}")
  done
  print; ui::table $rows

  rows=($'link\tstatus\ttarget')
  for n in $GDAAS_LINKS; do
    case $(links::status $n) in
      linked) st='✓ linked' ;;
      missing) st='✗ missing'; (( problems++ )) ;;
      *) st='⚠ a file of yours is in the way'; (( problems++ )) ;;
    esac
    rows+=("$n"$'\t'"$st"$'\t'"$(links::describe $n)")
  done
  print; ui::table $rows

  print
  if (( ${GDAAS_SKIP_TOOLS[(Ie)font]} )); then
    ui::step skip "Nerd Font" '' "skipped in config"
  elif ! gdaas::has_desktop; then
    ui::step skip "Nerd Font" '' "no desktop (set the font in your local terminal)"
  elif tools::is_current font; then
    ui::step ok "Nerd Font" '' "JetBrainsMono"
  else
    ui::step fail "Nerd Font" '' "missing"; (( problems++ ))
  fi
  if [[ -r $ZINIT_HOME/zinit.zsh ]]; then ui::step ok zinit '' "${ZINIT_HOME/#$HOME/~}"
  else ui::step fail zinit '' "missing"; (( problems++ )); fi
  [[ ${GDAAS_OFFLINE:-0} == 1 ]] && ui::step warn "offline mode" '' "installed from a bundle; 'gdaas update' once online"

  zmodload zsh/datetime
  local start=$EPOCHREALTIME
  repeat 3 zsh -i -c exit </dev/null >/dev/null 2>&1
  ms=$(( (EPOCHREALTIME - start) * 1000 / 3 ))
  if (( ms < 100 )); then ui::step ok startup "${ms}ms" "target < 100ms"
  elif (( ms < 300 )); then ui::step warn startup "${ms}ms" "target < 100ms"
  else ui::step fail startup "${ms}ms" "slow; try 'zsh -xi -c exit' to see why"; (( problems++ )); fi

  print
  if (( problems == 0 )); then ui::ok "all good"; return 0; fi
  ui::warn "$problems problem(s) — run 'gdaas install' to fix"
  return 1
}
