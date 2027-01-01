source $GDAAS_ROOT/lib/core.zsh
gdaas::require ui os zinit
source $GDAAS_ROOT/defaults.zsh

# Bug found by e2e: zinit runs compinit after installing completions, and a
# second compinit in the same shell aborts it. Each download must run in a
# fresh subshell so no zinit state leaks from one plugin to the next.
test_fetch_all_isolates_each_download() {
  mkdir -p ${ZINIT_HOME}; : > $ZINIT_HOME/zinit.zsh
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
