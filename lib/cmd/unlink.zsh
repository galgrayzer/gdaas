gdaas::require link links

cmd::unlink() { # [name...]
  local n
  integer bad=0
  for n in ${@:-$GDAAS_LINKS}; do
    if links::remove $n; then ui::step ok $n '' "unlinked"; else ui::step fail $n; bad=1; fi
  done
  return bad
}
