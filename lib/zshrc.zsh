# gdaas::ensure_zshrc — put `source ~/.gdaas/init.zsh` at the top of .zshrc once.
# A symlinked .zshrc (stow, chezmoi, home-manager) stays a link: the file it
# points to is rewritten in place, keeping its inode and mode.
gdaas::ensure_zshrc() {
  emulate -L zsh
  local rc=${ZDOTDIR:-$HOME}/.zshrc real old=''
  real=${rc:A}
  if [[ -f $real ]] && grep -qF '.gdaas/init.zsh' $real; then return 0; fi
  if [[ -f $real ]]; then
    [[ -e $rc.gdaas-bak ]] || cp -- $real $rc.gdaas-bak || return 1
    old="$(cat -- $real; print x)"; old=${old%x}
  fi
  {
    print -rl -- '# GDaaS: terminal setup (https://github.com/galgrayzer/gdaas)' 'source ~/.gdaas/init.zsh' ''
    print -rn -- "$old"
  } >| $real
}
