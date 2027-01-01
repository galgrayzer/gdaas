# Bug found by e2e: `~/.gdaas/bin/gdaas doctor` run outside a GDaaS shell
# (PATH without ~/.local/bin) reported every installed tool as missing.
test_cli_finds_tools_in_gdaas_bin_without_path() {
  mkdir -p $HOME/.local/bin
  print '#!/bin/sh' > $HOME/.local/bin/fzf; chmod +x $HOME/.local/bin/fzf
  local out=$(PATH=/usr/bin:/bin zsh $GDAAS_ROOT/bin/gdaas doctor 2>&1)
  assert_contains '~/.local/bin/fzf' "$out"
}
