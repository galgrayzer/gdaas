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

test_survives_ksharrays_and_posix_identifiers() {
  config 'GDAAS_MODULES=(one two); GDAAS_AUTO_INSTALL=0; GDAAS_SKIP_TOOLS=(gum)'
  module one 'ONE=1'
  module two 'TWO=2'
  local cmd="source $GDAAS_ROOT/init.zsh 2>&1; print ONE=\$ONE TWO=\$TWO; print NPATH=\${#path[@]}"
  local base=$(PATH=/usr/bin:/bin:/usr/sbin zsh -fc "$cmd" | grep NPATH)
  local out=$(PATH=/usr/bin:/bin:/usr/sbin zsh -fc "setopt ksharrays posix_identifiers; $cmd")
  assert_contains 'ONE=1 TWO=2' "$out"
  assert_contains "$base" "$out"
  [[ $out != *'bad math'* ]] || { print -ru2 -- "    $out"; return 1 }
}

test_ksharrays_lists_every_missing_tool() {
  config 'GDAAS_MODULES=(); GDAAS_AUTO_INSTALL=0; GDAAS_SKIP_TOOLS=(gum)'
  local out=$(PATH=/usr/bin:/bin zsh -fc "setopt ksharrays; source $GDAAS_ROOT/init.zsh" 2>&1)
  assert_contains 'tools missing (' "$out"
  assert_contains 'nvim' "$out"
  assert_contains 'fzf' "$out"
  [[ $out != *'bad output format'* ]] || { print -ru2 -- "    $out"; return 1 }
}

test_ksharrays_reports_every_warning() {
  config 'GDAAS_MODULES=(nope1 nope2); GDAAS_AUTO_INSTALL=0; GDAAS_SKIP_TOOLS=(gum)'
  local out=$(PATH=/usr/bin:/bin zsh -fc "setopt ksharrays; source $GDAAS_ROOT/init.zsh" 2>&1)
  assert_contains "unknown module 'nope1'" "$out"
  assert_contains "unknown module 'nope2'" "$out"
}

test_shipped_modules_end_with_return_0() {
  local f last
  for f in $GDAAS_ROOT/modules/*.zsh; do
    last=$(tail -n 1 $f)
    [[ $last == 'return 0' ]] || { print -ru2 -- "    ${f:t} ends with: $last"; return 1 }
  done
}

test_sourcing_libs_keeps_user_options() {
  local f out
  for f in core os autoinstall zinit tools; do
    out=$(zsh -fc "setopt ksharrays; source $GDAAS_ROOT/lib/core.zsh; source $GDAAS_ROOT/lib/$f.zsh 2>/dev/null; [[ -o ksharrays ]] && print kept")
    assert_eq kept "$out" "lib/$f.zsh"
  done
}

# The shipped modules, zinit replaced by a stub that logs its calls (no network).
_init_default_modules() { # <setopt line run before init>
  config 'GDAAS_AUTO_INSTALL=0; GDAAS_SKIP_TOOLS=(nvim fzf eza bat rg zoxide lazygit gum jq)'
  mkdir -p $HOME/.local/share/zinit/zinit.git
  print -r -- "zinit() { print -r -- \"zinit \$*\" >> $HOME/zinit.log }" > $HOME/.local/share/zinit/zinit.git/zinit.zsh
  PATH=/usr/bin:/bin zsh -fc "$1
    source $GDAAS_ROOT/init.zsh
    print HISTSIZE=\$HISTSIZE; alias gp
    [[ -o sharehistory && -o hist_ignore_all_dups && -o hist_ignore_dups ]] && print history-options
    [[ \$(bindkey '^p') == *history-search-backward ]] && print keybindings" 2>&1
}

_default_modules_expected=$'HISTSIZE=5000\ngp=\'git push origin HEAD\'\nhistory-options\nkeybindings'

test_default_modules_load_cleanly() {
  assert_eq "$_default_modules_expected" "$(_init_default_modules :)"
  assert_contains 'zinit light romkatv/powerlevel10k' "$(<$HOME/zinit.log)"
  assert_contains 'zinit cdreplay -q' "$(<$HOME/zinit.log)"
}

test_default_modules_load_under_ksharrays_and_keep_user_options() {
  local out=$(_init_default_modules 'setopt ksharrays posix_identifiers no_hist_ignore_dups
    trap "[[ -o ksharrays && -o posix_identifiers ]] && print user-options-kept" EXIT')
  assert_eq "$_default_modules_expected"$'\nuser-options-kept' "$out"
  assert_contains 'zinit light romkatv/powerlevel10k' "$(<$HOME/zinit.log)"
  assert_contains 'zinit cdreplay -q' "$(<$HOME/zinit.log)"
}

# A fatal error (not just `return 1`) in a user file used to abort init.zsh and
# the rest of .zshrc in an interactive shell, silently.
test_fatal_error_in_a_module_or_user_file_does_not_stop_the_shell() {
  config 'GDAAS_MODULES=(bad good); GDAAS_AUTO_INSTALL=0; GDAAS_SKIP_TOOLS=(nvim fzf eza bat rg zoxide lazygit gum jq)
: ${nosuchvar?config-boom}'
  module bad ': ${nosuchvar?module-boom}'
  module good 'GOOD=1'
  print -r -- 'LOCAL=1; : ${nosuchvar?local-boom}' > $HOME/.config/gdaas/local.zsh
  print -r -- "source $GDAAS_ROOT/init.zsh; print rest-of-zshrc GOOD=\$GOOD LOCAL=\$LOCAL" > $HOME/.zshrc
  local out=$(zsh -fic "source $HOME/.zshrc" 2>&1 </dev/null)
  assert_contains 'rest-of-zshrc GOOD=1 LOCAL=1' "$out"
  assert_contains "module 'bad' failed to load" "$out"
  assert_contains "~/.config/gdaas/config.zsh failed to load" "$out"
  assert_contains "~/.config/gdaas/local.zsh failed to load" "$out"
}

test_user_files_ending_on_a_false_condition_are_not_failures() {
  config 'GDAAS_MODULES=(); GDAAS_AUTO_INSTALL=0; GDAAS_SKIP_TOOLS=(nvim fzf eza bat rg zoxide lazygit gum jq); [[ -e /nonexistent ]] && X=1'
  print -r -- '[[ -e /nonexistent ]] && Y=1' > $HOME/.config/gdaas/local.zsh
  assert_eq ok "$(zsh -fc "source $GDAAS_ROOT/init.zsh && print ok" 2>&1)"
}

# Shell start never downloads: without zinit, plugins.zsh fails (one grouped
# warning pointing at `gdaas doctor`) instead of cloning zinit at HEAD.
test_shell_start_does_not_clone_zinit() {
  config 'GDAAS_MODULES=(plugins); GDAAS_AUTO_INSTALL=0; GDAAS_SKIP_TOOLS=(nvim fzf eza bat rg zoxide lazygit gum jq)'
  git init --quiet $HOME/zinit-src
  print 'zinit() { :; }' > $HOME/zinit-src/zinit.zsh
  git -C $HOME/zinit-src add -A; git -C $HOME/zinit-src -c user.name=t -c user.email=t@t commit --quiet -m one
  local out=$(GDAAS_ZINIT_REPO=$HOME/zinit-src zsh -fc "source $GDAAS_ROOT/init.zsh" 2>&1)
  assert_contains "module 'plugins' failed to load" "$out"
  assert_fail test -e $HOME/.local/share/zinit
}
