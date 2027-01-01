# gdaas::ensure_zshrc — put `source ~/.gdaas/init.zsh` at the top of .zshrc once.
gdaas::ensure_zshrc() {
  local rc=${ZDOTDIR:-$HOME}/.zshrc tmp
  if [[ -f $rc ]] && grep -qF '.gdaas/init.zsh' $rc; then return 0; fi
  tmp=$(mktemp)
  print -rl -- '# GDaaS: terminal setup (https://github.com/galgrayzer/gdaas)' 'source ~/.gdaas/init.zsh' '' > $tmp
  if [[ -f $rc ]]; then
    [[ -e $rc.gdaas-bak ]] || cp -- $rc $rc.gdaas-bak
    cat -- $rc >> $tmp
  fi
  mv -- $tmp $rc
}
