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
