test_doctor_reports_missing_tools_and_links() {
  local out st=0
  out=$(PATH=/usr/bin:/bin zsh $GDAAS_ROOT/bin/gdaas doctor 2>&1) || st=$?
  assert_eq 1 $st
  assert_contains 'nvim' "$out"
  assert_contains '✗ missing' "$out"
  assert_contains "run 'gdaas install'" "$out"
}

test_doctor_shows_links() {
  zsh $GDAAS_ROOT/bin/gdaas link tmux >/dev/null
  local out=$(zsh $GDAAS_ROOT/bin/gdaas doctor 2>&1)
  assert_contains '✓ linked' "$out"
}

test_init_hints_missing_tools() {
  mkdir -p $HOME/.config/gdaas
  print 'GDAAS_MODULES=(); GDAAS_AUTO_INSTALL=0; GDAAS_SKIP_TOOLS=(gum)' > $HOME/.config/gdaas/config.zsh
  local out=$(PATH=/usr/bin:/bin zsh -fc "source $GDAAS_ROOT/init.zsh" 2>&1)
  assert_contains 'tools missing' "$out"
  assert_contains 'nvim' "$out"
}
