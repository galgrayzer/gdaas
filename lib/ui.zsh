# Terminal UI helpers. Pure zsh, no dependencies. Color only when stdout is a
# terminal and NO_COLOR is unset; GDAAS_UI_COLOR=0|1 forces it.

ui::init() {
  typeset -gi UI_COLOR=0
  if [[ -n ${GDAAS_UI_COLOR:-} ]]; then
    UI_COLOR=$GDAAS_UI_COLOR
  elif [[ -t 1 && -z ${NO_COLOR:-} && ${TERM:-dumb} != dumb ]]; then
    UI_COLOR=1
  fi
  if (( UI_COLOR )); then
    typeset -gA UI=(reset $'\e[0m' bold $'\e[1m' dim $'\e[2m' red $'\e[31m'
      green $'\e[32m' yellow $'\e[33m' blue $'\e[34m' cyan $'\e[36m')
  else
    typeset -gA UI=(reset '' bold '' dim '' red '' green '' yellow '' blue '' cyan '')
  fi
}
ui::init

ui::info()  { print -r -- "${UI[blue]}›${UI[reset]} $*" }
ui::ok()    { print -r -- "${UI[green]}✓${UI[reset]} $*" }
ui::warn()  { print -ru2 -- "${UI[yellow]}⚠${UI[reset]} $*" }
ui::error() { print -ru2 -- "${UI[red]}✗${UI[reset]} $*" }

ui::repeat() { # <char> <count>
  local s=''
  repeat $2; do s+=$1; done
  print -rn -- "$s"
}

ui::bar() { # <percent> [width]
  integer pct=$1 width=${2:-10} full
  full=$(( pct * width / 100 ))
  (( full > width )) && full=width
  (( full < 0 )) && full=0
  print -rn -- "$(ui::repeat █ $full)$(ui::repeat ░ $(( width - full )))"
}

ui::step() { # <ok|fail|warn|skip> <name> [version] [detail]
  local icon color
  case $1 in
    ok) icon=✓ color=green ;;
    fail) icon=✗ color=red ;;
    warn) icon=⚠ color=yellow ;;
    *) icon=· color=dim ;;
  esac
  printf ' %s%s%s %-14s %s%-10s%s %s\n' "${UI[$color]}" "$icon" "${UI[reset]}" \
    "$2" "${UI[dim]}" "${3:-}" "${UI[reset]}" "${4:-}"
}

ui::box() { # <title> [line...]
  local title=$1 line; shift
  integer w=$(( ${#title} + 4 ))
  for line in "$@"; do
    (( ${#line} + 2 > w )) && w=$(( ${#line} + 2 ))
  done
  (( w < 40 )) && w=40
  print -r -- "${UI[cyan]}╭─ ${UI[bold]}$title${UI[reset]}${UI[cyan]} $(ui::repeat ─ $(( w - ${#title} - 3 )))╮${UI[reset]}"
  for line in "$@"; do
    print -r -- "${UI[cyan]}│${UI[reset]} ${(r:$(( w - 2 )):)line} ${UI[cyan]}│${UI[reset]}"
  done
  print -r -- "${UI[cyan]}╰$(ui::repeat ─ $w)╯${UI[reset]}"
}

ui::table() { # <row...> — tab-separated columns, first row is the header
  setopt local_options extended_glob
  local -a widths row
  local r out
  integer i first=1
  for r in "$@"; do
    row=("${(@ps:\t:)r}")
    for i in {1..$#row}; do
      (( ${#row[i]} > ${widths[i]:-0} )) && widths[i]=${#row[i]}
    done
  done
  for r in "$@"; do
    row=("${(@ps:\t:)r}"); out=''
    for i in {1..$#row}; do
      out+="${(r:$(( widths[i] + 2 )):)row[i]}"
    done
    out=${out%%[[:space:]]#}
    if (( first )); then
      print -r -- " ${UI[bold]}$out${UI[reset]}"; first=0
    else
      print -r -- " $out"
    fi
  done
}

ui::spin() { # <label> <cmd...>
  setopt local_options no_monitor no_notify
  local label=$1 log=${GDAAS_LOG:-/dev/null}; shift
  if (( ! UI_COLOR )); then
    "$@" >>$log 2>&1
    return
  fi
  zmodload zsh/zselect
  "$@" >>$log 2>&1 &
  local pid=$!
  local -a frames=(⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏)
  integer i=0
  while kill -0 $pid 2>/dev/null; do
    printf '\r %s%s%s %s' "${UI[cyan]}" "${frames[i % 10 + 1]}" "${UI[reset]}" "$label"
    (( ++i ))
    zselect -t 10
  done
  printf '\r\e[2K'
  wait $pid
}

ui::choose_many() { # <header> <selected-csv> <option...>
  local header=$1 selected=$2; shift 2
  if (( $+commands[gum] )) && [[ -t 0 ]]; then
    gum choose --no-limit --header "$header" --selected "$selected" -- "$@"
    return
  fi
  local -a opts=("$@") on
  local o reply
  integer i
  for o in "${opts[@]}"; do
    if [[ ,$selected, == *,$o,* ]]; then on+=1; else on+=0; fi
  done
  while true; do
    print -ru2 -- "${UI[bold]}$header${UI[reset]}"
    for i in {1..$#opts}; do
      print -ru2 -- "  $i) [$( (( on[i] )) && print x || print ' ')] ${opts[i]}"
    done
    print -nu2 -- "Toggle numbers (space-separated), Enter to accept: "
    read -r reply </dev/tty || break
    [[ -z $reply ]] && break
    for i in ${=reply}; do
      (( i >= 1 && i <= $#opts )) && on[i]=$(( 1 - on[i] ))
    done
  done
  for i in {1..$#opts}; do
    (( on[i] )) && print -r -- "${opts[i]}"
  done
  return 0
}

ui::choose_one() { # <header> <option...>
  local header=$1; shift
  if (( $+commands[gum] )) && [[ -t 0 ]]; then
    gum choose --header "$header" -- "$@"
    return
  fi
  local PS3="$header: " opt
  select opt in "$@"; do
    [[ -n $opt ]] && { print -r -- "$opt"; return 0 }
  done </dev/tty
  return 1
}

ui::confirm() { # <question>
  if (( $+commands[gum] )) && [[ -t 0 ]]; then
    gum confirm -- "$1"
    return
  fi
  local reply
  print -nu2 -- "$1 [y/N] "
  read -r reply </dev/tty || return 1
  [[ $reply == [yY]* ]]
}
