source $GDAAS_ROOT/lib/core.zsh
gdaas::require ui os zinit
source $GDAAS_ROOT/defaults.zsh

# Bug found by e2e: zinit runs compinit after installing completions, and a
# second compinit in the same shell aborts it. Each download must run in a
# fresh subshell so no zinit state leaks from one plugin to the next.
test_fetch_all_isolates_each_download() {
  mkdir -p ${ZINIT_HOME}; : > $ZINIT_HOME/zinit.zsh
  gdaas::zinit_pin() { return 0 }
  typeset -g _zinit_state=''
  zinit() {
    [[ -z $_zinit_state ]] || return 1   # state left over from an earlier call
    _zinit_state=$2
    print -r -- "$1 $2" >> $HOME/zinit.log
  }
  assert_ok gdaas::zinit_fetch_all
  local -a calls=("${(@f)$(<$HOME/zinit.log)}")
  assert_eq $(( $#GDAAS_ZINIT_PLUGINS + 1 + $#GDAAS_OMZ_PLUGINS )) $#calls
}

# zinit is pinned: GDAAS_ZINIT_REF in lib/versions.zsh, checked out after
# the (shallow) clone, fetched by hash when the clone lacks it.
zinit_src() { # → a local "zinit" repo with two commits; prints the first hash
  local r=$HOME/zinit-src
  git init --quiet $r
  git -C $r config uploadpack.allowAnySHA1InWant true
  print one > $r/zinit.zsh; git -C $r add -A; git -C $r -c user.name=t -c user.email=t@t commit --quiet -m one
  git -C $r rev-parse HEAD
  print two > $r/zinit.zsh; git -C $r -c user.name=t -c user.email=t@t commit --quiet -am two
}

test_zinit_pin_checks_out_the_pinned_commit() {
  local first=$(zinit_src)
  GDAAS_ZINIT_REPO=file://$HOME/zinit-src
  gdaas::require versions
  GDAAS_ZINIT_REF=$first
  assert_ok gdaas::zinit_ensure
  assert_eq two "$(<$ZINIT_HOME/zinit.zsh)"
  assert_ok gdaas::zinit_pin
  assert_eq $first "$(git -C $ZINIT_HOME rev-parse HEAD)"
  assert_eq one "$(<$ZINIT_HOME/zinit.zsh)"
}

test_zinit_pin_offline_without_the_commit_fails() {
  local first=$(zinit_src)
  GDAAS_ZINIT_REPO=file://$HOME/zinit-src
  gdaas::require versions
  GDAAS_ZINIT_REF=$first
  gdaas::zinit_ensure
  GDAAS_OFFLINE=1
  assert_fail gdaas::zinit_pin
}

test_versions_pin_zinit_by_full_hash() {
  gdaas::require versions
  [[ $GDAAS_ZINIT_REF =~ '^[0-9a-f]{40}$' ]]
}
