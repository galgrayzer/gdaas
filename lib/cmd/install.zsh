gdaas::require link links tools versions fetch zinit install

cmd::install() { # [--from <bundle>]
  local from=''
  while (( $# )); do
    case $1 in
      --from) from=${2:-}; shift $(( $# > 1 ? 2 : 1 )) ;;
      --from=*) from=${1#*=}; shift ;;
      *) ui::error "unknown option: $1"; return 2 ;;
    esac
  done
  if [[ -n $from ]]; then
    gdaas::require bundle
    bundle::use $from || return 1
  fi
  install::run
}
