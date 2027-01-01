source $GDAAS_ROOT/lib/core.zsh
gdaas::require ui os link links tools versions fetch zinit install
source $GDAAS_ROOT/defaults.zsh

test_base_skips_when_commands_present() {
  GDAAS_BASE_CMDS=(sh)
  assert_contains 'base packages' "$(install::base)"
}

test_base_warns_without_package_manager() {
  GDAAS_BASE_CMDS=(definitely-not-a-command)
  GDAAS_UNAME_S=Linux; GDAAS_OS_RELEASE=$HOME/none
  local out st=0
  out=$(install::base) || st=$?
  assert_eq 1 $st
  assert_contains 'unknown package manager' "$out"
}

test_font_skipped_without_desktop() {
  GDAAS_UNAME_S=Linux; unset DISPLAY WAYLAND_DISPLAY
  assert_contains 'skipped (no desktop)' "$(install::font)"
}

test_tool_up_to_date_is_not_reinstalled() {
  GDAAS_UNAME_S=Linux
  mkdir -p $GDAAS_BIN; print '#!/bin/sh' > $GDAAS_BIN/fzf; chmod +x $GDAAS_BIN/fzf
  tools::mark_installed fzf
  assert_contains 'up to date' "$(install::tool fzf)"
}

test_skip_tools_are_not_installed() {
  GDAAS_SKIP_TOOLS=($GDAAS_TOOLS font)
  GDAAS_LINKS=()
  install::base()    { ui::step ok "base packages" }
  install::brew()    { return 0 }
  install::plugins() { ui::step ok plugins }
  install::nvim_plugins() { ui::step ok "neovim plugins" }
  local out=$(install::run)
  assert_contains 'done' "$out"
  assert_file $GDAAS_STATE/installed
}

test_failure_leaves_no_installed_marker() {
  GDAAS_SKIP_TOOLS=($GDAAS_TOOLS font); GDAAS_LINKS=()
  install::base()    { return 0 }
  install::brew()    { return 0 }
  install::plugins() { ui::step fail plugins; return 1 }
  install::nvim_plugins() { return 0 }
  local st=0
  install::run >/dev/null 2>&1 || st=$?
  assert_eq 1 $st
  assert_fail test -e $GDAAS_STATE/installed
}

# Bug found by e2e: on a fresh machine ~/.local/bin is not on PATH yet, so the
# neovim-plugins step said "nvim not installed" right after installing nvim.
test_run_uses_tools_just_installed_in_gdaas_bin() {
  GDAAS_SKIP_TOOLS=($GDAAS_TOOLS font); GDAAS_LINKS=(nvim)
  install::base()    { return 0 }
  install::brew()    { return 0 }
  install::plugins() { return 0 }
  links::apply_all() { return 0 }
  mkdir -p $GDAAS_BIN
  print -rl '#!/bin/sh' 'touch "$HOME/nvim-ran"' > $GDAAS_BIN/nvim; chmod +x $GDAAS_BIN/nvim
  path=(/usr/bin /bin)
  install::run >/dev/null 2>&1
  assert_file $HOME/nvim-ran
}

# Bug found by e2e: LazyVim's first start rewrote lazy-lock.json (plugins
# installed at their latest commits), leaving the repo dirty and the plugins
# off their pins. The restore runs again against the original lockfile.
fake_nvim() { # <script body> — nvim stub that logs its calls
  mkdir -p $HOME/stubs
  print -rl '#!/bin/sh' 'echo call >> "$HOME/nvim.log"' "$1" > $HOME/stubs/nvim
  chmod +x $HOME/stubs/nvim
  path=($HOME/stubs $path)
}

test_lazy_restore_puts_back_a_rewritten_lockfile() {
  print pinned > $HOME/lock.json
  # First start rewrites the lock; later restores leave it alone.
  fake_nvim '[ -e "$HOME/started" ] || { echo latest > "$HOME/lock.json"; touch "$HOME/started"; }'
  assert_ok install::lazy_restore $HOME/lock.json
  assert_eq pinned "$(<$HOME/lock.json)"
  local -a calls=("${(@f)$(<$HOME/nvim.log)}")
  assert_eq 2 $#calls
}

test_lazy_restore_runs_once_when_lockfile_is_kept() {
  print pinned > $HOME/lock.json
  fake_nvim ':'
  assert_ok install::lazy_restore $HOME/lock.json
  local -a calls=("${(@f)$(<$HOME/nvim.log)}")
  assert_eq 1 $#calls
}

test_lazy_restore_fails_when_nvim_fails() {
  print pinned > $HOME/lock.json
  fake_nvim 'exit 1'
  assert_fail install::lazy_restore $HOME/lock.json
}

test_lazy_restore_fails_and_keeps_lockfile_when_second_restore_rewrites_it() {
  print pinned > $HOME/lock.json
  fake_nvim 'echo latest > "$HOME/lock.json"'
  local out st=0
  out=$(install::lazy_restore $HOME/lock.json 2>&1) || st=$?
  assert_eq 1 $st
  assert_eq pinned "$(<$HOME/lock.json)"
  assert_contains 'not all at their lazy-lock.json commits' "$out"
}

test_from_without_value_is_a_usage_error() {
  source $GDAAS_ROOT/lib/cmd/install.zsh
  local out st=0
  out=$(cmd::install --from 2>&1) || st=$?
  assert_eq 2 $st
  assert_contains '--from needs a bundle file or directory' "$out"
  st=0; out=$(cmd::install --from= 2>&1) || st=$?
  assert_eq 2 $st
  st=0; out=$(cmd::install --from '' 2>&1) || st=$?
  assert_eq 2 $st
}
