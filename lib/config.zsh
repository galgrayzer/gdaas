# Editing ~/.config/gdaas/config.zsh. `gdaas config` owns only the block
# between the markers; anything else in the file is left alone.

typeset -ga GDAAS_KNOWN_OMZ=(git sudo kubectl kubectx command-not-found archlinux
  docker docker-compose aws gcloud terraform helm npm python golang rust fzf)

config::write_block() { # <file> <line...>
  local file=$1; shift
  local -a kept=() lines=()
  local -A drop=()
  integer i j n open=0
  if [[ -s $file ]]; then
    lines=("${(@f)$(<$file)}")
    n=$#lines
    for (( i = 1; i <= n; i++ )); do
      if [[ $lines[i] == '# >>> gdaas config >>>' ]]; then
        (( open )) && drop[$open]=1   # earlier start never closed: drop the marker line only
        open=$i
      elif [[ $lines[i] == '# <<< gdaas config <<<' ]]; then
        if (( open )); then
          for (( j = open; j <= i; j++ )); do drop[$j]=1; done
          open=0
        else
          drop[$i]=1                  # stray end marker
        fi
      fi
    done
    (( open )) && drop[$open]=1
    for (( i = 1; i <= n; i++ )); do
      (( ${+drop[$i]} )) || kept+=("$lines[i]")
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
