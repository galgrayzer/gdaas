# Which repo config goes where. gitconfig is included from ~/.gitconfig
# instead of replacing it, so name, email and machine settings stay local.
# claude links the Claude Code status line script and points "statusLine" in
# ~/.claude/settings.json at it.
typeset -gA GDAAS_LINK_SRC=(
  nvim      config/nvim
  p10k      config/p10k.zsh
  tmux      config/tmux.conf
  gitconfig config/gitconfig
  claude    config/claude/statusline.sh
)
typeset -gA GDAAS_LINK_DEST=(
  nvim ${XDG_CONFIG_HOME:-$HOME/.config}/nvim
  p10k $HOME/.p10k.zsh
  tmux $HOME/.tmux.conf
  claude $HOME/.claude/statusline.sh
)
typeset -g GDAAS_CLAUDE_SETTINGS=$HOME/.claude/settings.json

links::_known() {
  [[ -n ${GDAAS_LINK_SRC[$1]:-} ]] && return 0
  ui::error "unknown link: $1 (known: ${(k)GDAAS_LINK_SRC})"
  return 1
}

links::apply() { # <name>
  links::_known $1 || return 1
  local src=$GDAAS_ROOT/${GDAAS_LINK_SRC[$1]}
  local dest=${GDAAS_LINK_DEST[$1]:-}
  case $1 in
    gitconfig) link::git_include $src ;;
    claude) link::apply $src $dest && link::claude_statusline_apply $dest $GDAAS_CLAUDE_SETTINGS ;;
    *) link::apply $src $dest ;;
  esac
}

links::remove() { # <name>
  links::_known $1 || return 1
  local src=$GDAAS_ROOT/${GDAAS_LINK_SRC[$1]}
  local dest=${GDAAS_LINK_DEST[$1]:-}
  case $1 in
    gitconfig) link::git_uninclude $src ;;
    # The statusLine key goes only if nothing is left at its path: when a
    # script of the user's was moved back from .gdaas-bak, it still applies.
    claude)
      link::remove $src $dest || return 1
      [[ -e $dest ]] || link::claude_statusline_remove $dest $GDAAS_CLAUDE_SETTINGS ;;
    *) link::remove $src $dest ;;
  esac
}

links::status() { # <name> → linked | missing | conflict
  links::_known $1 || return 1
  local src=$GDAAS_ROOT/${GDAAS_LINK_SRC[$1]}
  if [[ $1 == gitconfig ]]; then link::git_status $src; else link::status $src ${GDAAS_LINK_DEST[$1]}; fi
}

links::describe() { # <name>
  case $1 in
    gitconfig) print "included from ~/.gitconfig" ;;
    claude) print "→ ${GDAAS_LINK_DEST[$1]/#$HOME/~} + statusLine in ${GDAAS_CLAUDE_SETTINGS/#$HOME/~}" ;;
    *) print "→ ${GDAAS_LINK_DEST[$1]/#$HOME/~}" ;;
  esac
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
