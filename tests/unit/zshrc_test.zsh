source $GDAAS_ROOT/lib/zshrc.zsh

test_creates_zshrc() {
  gdaas::ensure_zshrc
  assert_contains 'source ~/.gdaas/init.zsh' "$(<$HOME/.zshrc)"
}

test_prepends_once_with_backup() {
  print 'export MINE=1' > $HOME/.zshrc
  gdaas::ensure_zshrc; gdaas::ensure_zshrc
  local -a lines=("${(@f)$(<$HOME/.zshrc)}")
  assert_eq 'source ~/.gdaas/init.zsh' "$lines[2]"
  assert_eq 'export MINE=1' "$lines[-1]"
  assert_eq 1 ${#${(M)lines:#*gdaas/init.zsh*}}
  assert_eq 'export MINE=1' "$(<$HOME/.zshrc.gdaas-bak)"
}
