# Which repo config goes where. gitconfig is included from ~/.gitconfig
# instead of replacing it, so name, email and machine settings stay local.
typeset -gA GDAAS_LINK_SRC=(
  nvim      config/nvim
  p10k      config/p10k.zsh
  tmux      config/tmux.conf
  gitconfig config/gitconfig
)
typeset -gA GDAAS_LINK_DEST=(
  nvim ${XDG_CONFIG_HOME:-$HOME/.config}/nvim
  p10k $HOME/.p10k.zsh
  tmux $HOME/.tmux.conf
)

links::_known() {
  [[ -n ${GDAAS_LINK_SRC[$1]:-} ]] && return 0
  ui::error "unknown link: $1 (known: ${(k)GDAAS_LINK_SRC})"
  return 1
}

links::apply() { # <name>
  links::_known $1 || return 1
  local src=$GDAAS_ROOT/${GDAAS_LINK_SRC[$1]}
  if [[ $1 == gitconfig ]]; then link::git_include $src; else link::apply $src ${GDAAS_LINK_DEST[$1]}; fi
}

links::remove() { # <name>
  links::_known $1 || return 1
  local src=$GDAAS_ROOT/${GDAAS_LINK_SRC[$1]}
  if [[ $1 == gitconfig ]]; then link::git_uninclude $src; else link::remove $src ${GDAAS_LINK_DEST[$1]}; fi
}

links::status() { # <name> → linked | missing | conflict
  links::_known $1 || return 1
  local src=$GDAAS_ROOT/${GDAAS_LINK_SRC[$1]}
  if [[ $1 == gitconfig ]]; then link::git_status $src; else link::status $src ${GDAAS_LINK_DEST[$1]}; fi
}

links::describe() { # <name>
  if [[ $1 == gitconfig ]]; then print "included from ~/.gitconfig"
  else print "→ ${GDAAS_LINK_DEST[$1]/#$HOME/~}"; fi
}

links::apply_all() { # [name...] — default GDAAS_LINKS; prints a step per link
  local n
  integer bad=0
  for n in ${@:-$GDAAS_LINKS}; do
    if links::apply $n; then
      ui::step ok $n '' "$(links::describe $n)"
    else
      ui::step fail $n '' "see message above"; bad=1
    fi
  done
  return bad
}
