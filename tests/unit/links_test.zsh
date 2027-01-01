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

# claude: the status line script is linked and settings.json points at it.
_claude_cmd() { jq -r '.statusLine.command // empty' $HOME/.claude/settings.json }

test_claude_creates_link_and_settings() {
  links::apply claude
  assert_eq linked "$(links::status claude)"
  local real=( $HOME/.claude/statusline.sh(:A) )
  assert_eq ${GDAAS_ROOT:A}/config/claude/statusline.sh $real[1]
  assert_eq $HOME/.claude/statusline.sh "$(_claude_cmd)"
  assert_eq command "$(jq -r .statusLine.type $HOME/.claude/settings.json)"
  links::apply claude   # idempotent
  assert_eq $HOME/.claude/statusline.sh "$(_claude_cmd)"
}

test_claude_keeps_other_settings() {
  mkdir -p $HOME/.claude
  print '{"model":"opus","permissions":{"allow":["Bash"]}}' > $HOME/.claude/settings.json
  chmod 600 $HOME/.claude/settings.json
  links::apply claude
  assert_eq opus "$(jq -r .model $HOME/.claude/settings.json)"
  assert_eq Bash "$(jq -r '.permissions.allow[0]' $HOME/.claude/settings.json)"
  assert_eq $HOME/.claude/statusline.sh "$(_claude_cmd)"
  # zstat, not stat: `stat -f` is BSD's format flag but GNU's --file-system.
  zmodload -F zsh/stat b:zstat
  assert_eq 0100600 "$(zstat -o +mode $HOME/.claude/settings.json)"
  assert_eq '' "$(print $HOME/.claude/settings.json.*(N))" "temp file left behind"
  links::remove claude
  assert_eq null "$(jq -c .statusLine $HOME/.claude/settings.json)"
  assert_eq opus "$(jq -r .model $HOME/.claude/settings.json)"
}

test_claude_leaves_a_different_statusline() {
  mkdir -p $HOME/.claude
  print '{"statusLine":{"type":"command","command":"/mine.sh"}}' > $HOME/.claude/settings.json
  local out=$(links::apply claude 2>&1)
  assert_contains 'already has a statusLine' "$out"
  assert_eq /mine.sh "$(_claude_cmd)"
  links::remove claude
  assert_eq /mine.sh "$(_claude_cmd)"
}

test_claude_remove_restores_backup_and_keeps_its_setting() {
  mkdir -p $HOME/.claude
  print mine > $HOME/.claude/statusline.sh
  print "{\"statusLine\":{\"type\":\"command\",\"command\":\"$HOME/.claude/statusline.sh\"}}" > $HOME/.claude/settings.json
  links::apply claude
  assert_eq mine "$(<$HOME/.claude/statusline.sh.gdaas-bak)"
  links::remove claude
  assert_eq mine "$(<$HOME/.claude/statusline.sh)"
  # The restored script is still at that path, so the setting still applies.
  assert_eq $HOME/.claude/statusline.sh "$(_claude_cmd)"
}

test_claude_remove_deletes_our_key() {
  links::apply claude
  links::remove claude
  assert_fail test -e $HOME/.claude/statusline.sh
  assert_eq missing "$(links::status claude)"
  assert_eq '{}' "$(jq -c . $HOME/.claude/settings.json)"
}

test_claude_refuses_invalid_settings() {
  mkdir -p $HOME/.claude
  print 'not json' > $HOME/.claude/settings.json
  assert_fail links::apply claude
  assert_eq 'not json' "$(<$HOME/.claude/settings.json)"
}

test_claude_without_jq_prints_the_json() {
  mkdir -p $HOME/bin
  local b; for b in mkdir ln mv rm; do ln -s $(whence -p $b) $HOME/bin/$b; done
  local out=$(PATH=$HOME/bin; links::apply claude 2>&1)
  assert_contains '"statusLine"' "$out"
  assert_contains "$HOME/.claude/statusline.sh" "$out"
  assert_fail test -e $HOME/.claude/settings.json
  assert_eq linked "$(links::status claude)"
}
