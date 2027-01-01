#!/usr/bin/env zsh
# Runs every test_* function in tests/unit/*_test.zsh, each in its own zsh with
# a throwaway HOME so tests never touch the real machine.
# Usage: zsh tests/unit.zsh [pattern]   e.g. zsh tests/unit.zsh link
emulate -R zsh
ROOT=${0:a:h:h}
if [[ $(uname -s) == Darwin ]]; then export LC_ALL=en_US.UTF-8; else export LC_ALL=C.UTF-8; fi
# Same environment on every machine: the paths follow the throwaway HOME only if
# nothing from the caller's environment overrides them (GitHub's Linux runners
# export XDG_CONFIG_HOME=/home/runner/.config).
unset -m 'XDG_*' 'GDAAS_*' ZDOTDIR ZINIT_HOME
# CI has no terminal; make every machine look like that.
unset TERM
# No network: a test that reaches for it (a real zinit clone, a download) fails
# fast instead of passing slowly on a machine that happens to be online.
# git may only use local repositories; curl and git go through a dead proxy.
unset no_proxy NO_PROXY
export GIT_ALLOW_PROTOCOL=file
local proxy
for proxy in http_proxy https_proxy all_proxy HTTP_PROXY HTTPS_PROXY ALL_PROXY; do
  export $proxy=http://127.0.0.1:9
done
integer pass=0 fail=0
local file t tmp out disc disc_st disc_err
for file in $ROOT/tests/unit/*${1:-}*_test.zsh(N); do
  print -P "%B${file:t}%b"
  tmp=$(mktemp -d)
  disc=$(cd $tmp && HOME=$tmp GDAAS_ROOT=$ROOT GDAAS_UI_COLOR=0 \
    zsh -fc "source ${(q)ROOT}/tests/lib/assert.zsh; source ${(q)file} >/dev/null 2>$tmp/.disc-err || exit 1; print -l \${(ok)functions[(I)test_*]}")
  disc_st=$?
  disc_err=$(<$tmp/.disc-err)
  rm -rf -- $tmp
  if (( disc_st != 0 )) || [[ -z $disc ]]; then
    print -P "  %F{red}✗%f test discovery failed: ${file:t}"
    print -r -- "${disc_err:-no test_* functions defined}" | sed 's/^/    /'; (( fail++ )); continue
  fi
  for t in ${(f)disc}; do
    [[ -z $t ]] && continue
    tmp=$(mktemp -d)
    if out=$(cd $tmp && HOME=$tmp GDAAS_ROOT=$ROOT GDAAS_UI_COLOR=0 \
        zsh -fc "setopt err_exit; source ${(q)ROOT}/tests/lib/assert.zsh; source ${(q)file}; $t" 2>&1); then
      print -P "  %F{green}✓%f $t"; (( pass++ ))
    else
      print -P "  %F{red}✗%f $t"; print -r -- "$out" | sed 's/^/    /'; (( fail++ ))
    fi
    rm -rf -- $tmp
  done
done
print "\n$pass passed, $fail failed"
(( fail == 0 ))
