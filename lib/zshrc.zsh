# gdaas::ensure_zshrc [<gdaas dir>] — put `source <dir>/init.zsh` (default
# ~/.gdaas) at the top of .zshrc once.
# A symlinked .zshrc (stow, chezmoi, home-manager) stays a link: the file it
# points to is rewritten in place, keeping its inode and mode.
gdaas::ensure_zshrc() {
  emulate -L zsh
  local rc=${ZDOTDIR:-$HOME}/.zshrc dir=${1:-$HOME/.gdaas} real old='' line
  line="source ${dir/#$HOME\//~/}/init.zsh"
  real=${rc:A}
  # Any line naming <dir's last part>/init.zsh counts (`$HOME/.gdaas/init.zsh` too).
  if [[ -f $real ]] && grep -qF -- "${dir:t}/init.zsh" $real; then return 0; fi
  if [[ -f $real ]]; then
    [[ -e $rc.gdaas-bak ]] || cp -- $real $rc.gdaas-bak || return 1
    old="$(cat -- $real; print x)"; old=${old%x}
  fi
  {
    print -rl -- '# GDaaS: terminal setup (https://github.com/galgrayzer/gdaas)' "$line" ''
    print -rn -- "$old"
  } >| $real
}
