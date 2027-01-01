test_bootstrap_clones_and_adds_source_line() {
  git clone -q $GDAAS_ROOT $HOME/origin-copy
  GDAAS_REPO=$HOME/origin-copy zsh $GDAAS_ROOT/install.sh >/dev/null
  assert_file $HOME/.gdaas/init.zsh
  assert_contains 'source ~/.gdaas/init.zsh' "$(<$HOME/.zshrc)"
}

test_bootstrap_is_rerunnable() {
  git clone -q $GDAAS_ROOT $HOME/origin-copy
  GDAAS_REPO=$HOME/origin-copy zsh $GDAAS_ROOT/install.sh >/dev/null
  GDAAS_REPO=$HOME/origin-copy zsh $GDAAS_ROOT/install.sh >/dev/null
  assert_eq 1 $(grep -c 'gdaas/init.zsh' $HOME/.zshrc)
}

test_bootstrap_honours_gdaas_dir() {
  git clone -q $GDAAS_ROOT $HOME/origin-copy
  GDAAS_REPO=$HOME/origin-copy GDAAS_DIR=$HOME/opt/gd zsh $GDAAS_ROOT/install.sh >/dev/null
  assert_file $HOME/opt/gd/init.zsh
  assert_contains 'source ~/opt/gd/init.zsh' "$(<$HOME/.zshrc)"
}
