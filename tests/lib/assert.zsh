# Minimal assertions for plain-zsh tests. Tests run with err_exit, so a failing
# assertion (status 1) ends the test.

assert_eq() { # <expected> <actual> [message]
  [[ "$1" == "$2" ]] && return 0
  print -ru2 -- "    expected: ${(q+)1}"
  print -ru2 -- "    actual:   ${(q+)2}${3:+  ($3)}"
  return 1
}

assert_ok() {
  "$@" && return 0
  print -ru2 -- "    command failed: $*"
  return 1
}

assert_fail() {
  ! "$@" && return 0
  print -ru2 -- "    command should have failed: $*"
  return 1
}

assert_file() {
  [[ -e "$1" || -L "$1" ]] && return 0
  print -ru2 -- "    missing: $1"
  return 1
}

assert_contains() { # <needle> <haystack>
  [[ "$2" == *"$1"* ]] && return 0
  print -ru2 -- "    ${(q+)2}"
  print -ru2 -- "    does not contain ${(q+)1}"
  return 1
}
