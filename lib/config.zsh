# Editing ~/.config/gdaas/config.zsh. `gdaas config` owns only the block
# between the markers; anything else in the file is left alone.

typeset -ga GDAAS_KNOWN_OMZ=(git sudo kubectl kubectx command-not-found archlinux
  docker docker-compose aws gcloud terraform helm npm python golang rust fzf)

config::write_block() { # <file> <line...>
  local file=$1; shift
  local -a kept=() lines=()
  integer i j n end
  if [[ -s $file ]]; then
    lines=("${(@f)$(<$file)}")
    n=$#lines
    i=1
    while (( i <= n )); do
      if [[ $lines[i] == '# >>> gdaas config >>>' ]]; then
        end=0
        for (( j = i + 1; j <= n; j++ )); do
          if [[ $lines[j] == '# <<< gdaas config <<<' ]]; then end=$j; break; fi
        done
        # only a proper start..end pair is ours; a lone marker stays as text
        if (( end )); then i=$(( end + 1 )); continue; fi
      fi
      kept+=("$lines[i]")
      (( i++ ))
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

config::omz_options() { # known plugins plus the current ones, no duplicates
  print -rl -- ${(u)GDAAS_KNOWN_OMZ} ${(u)GDAAS_OMZ_PLUGINS} | awk '!seen[$0]++'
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
