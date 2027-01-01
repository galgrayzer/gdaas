config() { mkdir -p $HOME/.config/gdaas/modules; print -r -- "$1" > $HOME/.config/gdaas/config.zsh }
module() { print -r -- "$2" > $HOME/.config/gdaas/modules/$1.zsh }

test_loads_only_selected_modules() {
  config 'GDAAS_MODULES=(history); GDAAS_AUTO_INSTALL=0'
  local out=$(zsh -fc "source $GDAAS_ROOT/init.zsh 2>/dev/null; print \$HISTSIZE; alias gp || print no-alias")
  assert_eq $'5000\nno-alias' "$out"
}

test_user_module_failure_and_unknown_are_reported() {
  config 'GDAAS_MODULES=(mine broken nope); GDAAS_AUTO_INSTALL=0'
  module mine 'MINE=1'
  module broken 'return 1'
  local out=$(zsh -fc "source $GDAAS_ROOT/init.zsh; print MINE=\$MINE" 2>&1)
  assert_contains 'MINE=1' "$out"
  assert_contains "module 'broken' failed to load" "$out"
  assert_contains "unknown module 'nope'" "$out"
  assert_contains "run 'gdaas doctor'" "$out"
}

test_local_zsh_runs_last() {
  config 'GDAAS_MODULES=(mine); GDAAS_AUTO_INSTALL=0'
  module mine 'X=module'
  print 'X=local' > $HOME/.config/gdaas/local.zsh
  assert_eq local "$(zsh -fc "source $GDAAS_ROOT/init.zsh 2>/dev/null; print \$X")"
}

test_path_puts_local_bin_and_cli_first() {
  config 'GDAAS_MODULES=(); GDAAS_AUTO_INSTALL=0'
  local -a p=("${(@f)$(zsh -fc "source $GDAAS_ROOT/init.zsh 2>/dev/null; print -l \$path[1,2]")}")
  assert_eq $HOME/.local/bin "$p[1]"
  assert_eq $GDAAS_ROOT/bin "$p[2]"
}

test_offline_marker_exports_flag() {
  config 'GDAAS_MODULES=(); GDAAS_AUTO_INSTALL=0'
  mkdir -p $HOME/.local/state/gdaas; touch $HOME/.local/state/gdaas/offline
  assert_eq 1 "$(zsh -fc "source $GDAAS_ROOT/init.zsh 2>/dev/null; print \$GDAAS_OFFLINE")"
}

test_no_helper_variables_leak() {
  config 'GDAAS_MODULES=(); GDAAS_AUTO_INSTALL=0'
  assert_eq '' "$(zsh -fc "source $GDAAS_ROOT/init.zsh 2>/dev/null; print -l \${(k)parameters[(I)_gdaas_*]}")"
}
