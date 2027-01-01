# The runner (tests/unit.zsh) must give every test the same environment on
# every machine, whatever the caller exported.

test_no_xdg_or_gdaas_overrides_reach_tests() {
  assert_eq '' "${(k)parameters[(I)XDG_*]}"
  local -a gdaas=(${(k)parameters[(I)GDAAS_*]})
  gdaas=(${gdaas:#GDAAS_(ROOT|UI_COLOR)})
  assert_eq '' "${gdaas[*]}"
  assert_eq '' "${ZDOTDIR:-}${ZINIT_HOME:-}"
}

test_paths_follow_home_even_when_caller_sets_xdg() {
  # Writable, so a leak shows up as files written there (the config suite once
  # wrote <XDG_CONFIG_HOME>/gdaas/modules/work.zsh).
  local x=$HOME/caller out
  mkdir -p $x/config $x/data $x/state $x/cache
  out=$(cd $GDAAS_ROOT && XDG_CONFIG_HOME=$x/config XDG_DATA_HOME=$x/data XDG_STATE_HOME=$x/state \
    XDG_CACHE_HOME=$x/cache ZDOTDIR=$x GDAAS_OFFLINE=1 GDAAS_CACHE=$x/cache zsh tests/unit.zsh 'link' 2>&1)
  assert_contains ', 0 failed' "$out"
  out=$(cd $GDAAS_ROOT && XDG_CONFIG_HOME=$x/config XDG_DATA_HOME=$x/data XDG_STATE_HOME=$x/state \
    XDG_CACHE_HOME=$x/cache ZDOTDIR=$x GDAAS_OFFLINE=1 GDAAS_CACHE=$x/cache zsh tests/unit.zsh 'config' 2>&1)
  assert_contains ', 0 failed' "$out"
  assert_eq '' "$(cd $x && find . -mindepth 1 ! -path ./config ! -path ./data ! -path ./state ! -path ./cache)"
}

test_no_terminal() {
  assert_eq '' "${TERM:-}"
}

test_network_is_unreachable() {
  local st=0 t0=$SECONDS
  git clone --quiet --depth 1 https://github.com/zdharma-continuum/zinit.git $HOME/z 2>/dev/null || st=$?
  assert_eq 1 $(( st != 0 )) 'git clone over https must fail'
  assert_fail curl -fsI --max-time 5 https://github.com
  assert_ok test $(( SECONDS - t0 )) -lt 5
}
