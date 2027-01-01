#!/usr/bin/env zsh
# Runs every test_* function in tests/unit/*_test.zsh, each in its own zsh with
# a throwaway HOME so tests never touch the real machine.
# Usage: zsh tests/unit.zsh [pattern]   e.g. zsh tests/unit.zsh link
emulate -R zsh
ROOT=${0:a:h:h}
if [[ $(uname -s) == Darwin ]]; then export LC_ALL=en_US.UTF-8; else export LC_ALL=C.UTF-8; fi
integer pass=0 fail=0
local file t tmp out
for file in $ROOT/tests/unit/*${1:-}*_test.zsh(N); do
  print -P "%B${file:t}%b"
  for t in ${(f)"$(zsh -fc "source ${(q)file}; print -l \${(ok)functions[(I)test_*]}" 2>/dev/null)"}; do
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
