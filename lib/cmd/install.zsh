gdaas::require link links tools versions fetch zinit install

cmd::install() { # [--from <bundle>]
  local from=''
  while (( $# )); do
    case $1 in
      --from) from=${2:-}; shift $(( $# > 1 ? 2 : 1 ))
        [[ -n $from ]] || { ui::error "--from needs a bundle file or directory"; return 2 } ;;
      --from=*) from=${1#*=}; shift
        [[ -n $from ]] || { ui::error "--from needs a bundle file or directory"; return 2 } ;;
      *) ui::error "unknown option: $1"; return 2 ;;
    esac
  done
  [[ -n $from ]] || { install::run; return }
  gdaas::require bundle
  {
    bundle::use $from && install::run
  } always {
    [[ -n ${GDAAS_BUNDLE_TMP:-} ]] && rm -rf -- $GDAAS_BUNDLE_TMP
    unset GDAAS_BUNDLE_TMP
  }
}
