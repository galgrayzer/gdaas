source $GDAAS_ROOT/lib/core.zsh
source $GDAAS_ROOT/lib/ui.zsh
source $GDAAS_ROOT/lib/link.zsh
source $GDAAS_ROOT/lib/links.zsh

test_require_sources_once() {
  gdaas::require os
  assert_ok typeset -f gdaas::target
  assert_eq 1 "${GDAAS_LOADED[os]}"
}

test_paths_follow_home() {
  assert_eq $HOME/.config/gdaas $GDAAS_CONFIG_DIR
  assert_eq $HOME/.local/state/gdaas $GDAAS_STATE
  assert_eq $HOME/.local/bin $GDAAS_BIN
}

test_link_p10k_points_into_repo() {
  links::apply p10k
  assert_eq linked "$(links::status p10k)"
  local real=( $HOME/.p10k.zsh(:A) )
  assert_eq ${GDAAS_ROOT:A}/config/p10k.zsh $real[1]
}

test_gitconfig_is_included_not_linked() {
  unset GIT_CONFIG_GLOBAL
  links::apply gitconfig
  assert_eq $GDAAS_ROOT/config/gitconfig "$(git config --global --get-all include.path)"
  assert_eq linked "$(links::status gitconfig)"
  links::remove gitconfig
  assert_eq missing "$(links::status gitconfig)"
}

test_unknown_link_fails() {
  assert_fail links::apply nope
}

test_cli_link_and_unlink() {
  print mine > $HOME/.tmux.conf
  local out=$(zsh $GDAAS_ROOT/bin/gdaas link tmux)
  assert_contains 'tmux' "$out"
  assert_eq mine "$(<$HOME/.tmux.conf.gdaas-bak)"
  zsh $GDAAS_ROOT/bin/gdaas unlink tmux >/dev/null
  assert_eq mine "$(<$HOME/.tmux.conf)"
}

test_cli_unknown_command_exits_2() {
  local st=0
  zsh $GDAAS_ROOT/bin/gdaas frobnicate 2>/dev/null || st=$?
  assert_eq 2 $st
}

test_cli_help_lists_commands() {
  local out=$(zsh $GDAAS_ROOT/bin/gdaas help)
  assert_contains 'install' "$out"
  assert_contains 'bundle' "$out"
}

# README's command table lists every command and every option it parses.
test_readme_documents_every_command_and_option() {
  setopt local_options extended_glob
  local readme="$(<$GDAAS_ROOT/README.md)" f name opt
  for f in $GDAAS_ROOT/lib/cmd/*.zsh; do
    name=${f:t:r}
    [[ $name == help ]] && continue
    assert_contains "\`gdaas $name" "$readme"
    for opt in ${(u)${(M)${(f)"$(<$f)"}:#*--[a-z]##\)*}//(#b)*(--[a-z]##)\)*/$match[1]}; do
      assert_contains "$opt" "$readme"
    done
  done
}
