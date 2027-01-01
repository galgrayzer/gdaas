# Editing ~/.config/gdaas/config.zsh. `gdaas config` owns only the block
# between the markers; anything else in the file is left alone.

typeset -ga GDAAS_KNOWN_OMZ=(git sudo kubectl kubectx command-not-found archlinux
  docker docker-compose aws gcloud terraform helm npm python golang rust fzf)

config::write_block() { # <file> <line...>
  local file=$1; shift
  local -a kept=()
  local line
  integer inside=0
  if [[ -r $file ]]; then
    for line in "${(@f)$(<$file)}"; do
      if [[ $line == '# >>> gdaas config >>>' ]]; then inside=1; continue; fi
      if [[ $line == '# <<< gdaas config <<<' ]]; then inside=0; continue; fi
      (( inside )) || kept+=("$line")
    done
  fi
  mkdir -p -- ${file:h}
  {
    (( $#kept )) && print -rl -- "${kept[@]}"
    print -r -- '# >>> gdaas config >>>'
    print -rl -- "$@"
    print -r -- '# <<< gdaas config <<<'
  } >| $file
}

config::available_modules() {
  local -a names
  local f
  # repo modules in the default load order, then any others, then user modules
  names=($GDAAS_MODULES)
  for f in $GDAAS_ROOT/modules/*.zsh(N) $GDAAS_CONFIG_DIR/modules/*.zsh(N); do
    (( ${names[(Ie)${f:t:r}]} )) || names+=${f:t:r}
  done
  print -rl -- $names
}
