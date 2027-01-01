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
