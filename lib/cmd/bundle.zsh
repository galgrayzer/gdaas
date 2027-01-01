gdaas::require tools versions fetch zinit zshrc install bundle

cmd::bundle() { # [--target <t>] [--out <file>]
  local target='' out=''
  while (( $# )); do
    case $1 in
      --target) target=${2:-}; shift $(( $# > 1 ? 2 : 1 )) ;;
      --target=*) target=${1#*=}; shift ;;
      --out) out=${2:-}; shift $(( $# > 1 ? 2 : 1 )) ;;
      --out=*) out=${1#*=}; shift ;;
      *) ui::error "unknown option: $1"; return 2 ;;
    esac
  done
  if [[ -z $target ]]; then
    if [[ -t 0 ]]; then target=$(ui::choose_one "Target machine" $GDAAS_BUNDLE_TARGETS) || return 1
    else target=linux-x86_64; fi
  fi
  : >| $GDAAS_LOG
  bundle::build $target ${out:-$PWD/gdaas-bundle-$target.tar.gz}
}
