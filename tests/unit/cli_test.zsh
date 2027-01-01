# Bug found by e2e: `~/.gdaas/bin/gdaas doctor` run outside a GDaaS shell
# (PATH without ~/.local/bin) reported every installed tool as missing.
test_cli_finds_tools_in_gdaas_bin_without_path() {
  mkdir -p $HOME/.local/bin
  print '#!/bin/sh' > $HOME/.local/bin/fzf; chmod +x $HOME/.local/bin/fzf
  local out=$(PATH=/usr/bin:/bin zsh $GDAAS_ROOT/bin/gdaas doctor 2>&1)
  assert_contains '~/.local/bin/fzf' "$out"
}

# Bug found by e2e: `gdaas install --from <bundle>` died with "command not
# found: gdaas::ensure_zshrc" (lib/zshrc.zsh was never loaded), so an
# air-gapped install left no .zshrc line.
test_install_from_bundle_adds_zshrc_line() {
  GDAAS_UNAME_S=Linux; GDAAS_UNAME_M=x86_64
  local b=$HOME/b/gdaas-bundle-linux-x86_64
  mkdir -p $b/zinit $b/nvim-data
  print linux-x86_64 > $b/TARGET
  cp -R $GDAAS_ROOT $b/gdaas
  source $GDAAS_ROOT/lib/core.zsh
  gdaas::require ui os
  source $GDAAS_ROOT/defaults.zsh
  source $GDAAS_ROOT/lib/cmd/install.zsh
  install::run() { return 0 }
  cmd::install --from $b >/dev/null
  assert_contains 'source ~/.gdaas/init.zsh' "$(<$HOME/.zshrc)"
}

# `install --from <tarball>` unpacks into a temp dir (225 MB for a real
# bundle); it must be gone afterwards, whether the install worked or not.
test_install_from_tarball_removes_the_unpacked_copy() {
  GDAAS_UNAME_S=Linux; GDAAS_UNAME_M=x86_64
  local b=$HOME/b/gdaas-bundle-linux-x86_64
  mkdir -p $b/zinit $b/nvim-data $HOME/tmp
  print linux-x86_64 > $b/TARGET
  cp -R $GDAAS_ROOT $b/gdaas
  tar -czf $HOME/bundle.tar.gz -C $HOME/b gdaas-bundle-linux-x86_64
  source $GDAAS_ROOT/lib/core.zsh
  gdaas::require ui os
  source $GDAAS_ROOT/defaults.zsh
  source $GDAAS_ROOT/lib/cmd/install.zsh
  mktemp() { command mktemp -d $HOME/tmp/x.XXXXXX }   # macOS mktemp ignores TMPDIR
  local st
  for st in 0 1; do
    install::run() { [[ -r $GDAAS_CACHE/TARGET ]] && print -r -- used >> $HOME/log; return $st }
    cmd::install --from $HOME/bundle.tar.gz >/dev/null 2>&1 || true
    assert_eq '' "$(ls -A $HOME/tmp)" "after install::run returned $st"
  done
  assert_eq $'used\nused' "$(<$HOME/log)"
}
