source $GDAAS_ROOT/lib/core.zsh
source $GDAAS_ROOT/defaults.zsh
source $GDAAS_ROOT/lib/ui.zsh
source $GDAAS_ROOT/lib/config.zsh

test_write_block_creates_file() {
  config::write_block $HOME/c.zsh 'GDAAS_MODULES=(history)'
  assert_eq $'# >>> gdaas config >>>\nGDAAS_MODULES=(history)\n# <<< gdaas config <<<' "$(<$HOME/c.zsh)"
}

test_write_block_keeps_hand_written_lines() {
  print -l 'export FOO=1' '# >>> gdaas config >>>' 'OLD=1' '# <<< gdaas config <<<' 'alias x=y' > $HOME/c.zsh
  config::write_block $HOME/c.zsh 'NEW=1'
  assert_eq $'export FOO=1\nalias x=y\n# >>> gdaas config >>>\nNEW=1\n# <<< gdaas config <<<' "$(<$HOME/c.zsh)"
}

test_available_modules_lists_repo_then_user() {
  mkdir -p $GDAAS_CONFIG_DIR/modules; print '' > $GDAAS_CONFIG_DIR/modules/work.zsh
  local -a mods=(${(f)"$(config::available_modules)"})
  assert_eq history $mods[1]
  assert_eq work $mods[-1]
}

test_config_path_command() {
  assert_eq $HOME/.config/gdaas/config.zsh "$(zsh $GDAAS_ROOT/bin/gdaas config path)"
}
