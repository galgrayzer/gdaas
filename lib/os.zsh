# OS, architecture, package manager and environment detection.
# Test overrides: GDAAS_UNAME_S, GDAAS_UNAME_M, GDAAS_OS_RELEASE, GDAAS_OFFLINE.

gdaas::os() {
  emulate -L zsh
  case ${GDAAS_UNAME_S:-$(uname -s)} in
    Darwin) print darwin ;;
    Linux) print linux ;;
    *) print unknown ;;
  esac
}

gdaas::arch() {
  emulate -L zsh
  case ${GDAAS_UNAME_M:-$(uname -m)} in
    x86_64|amd64) print x86_64 ;;
    arm64|aarch64) print arm64 ;;
    *) print unknown ;;
  esac
}

gdaas::target() { print "$(gdaas::os)-$(gdaas::arch)" }
  emulate -L zsh

gdaas::distro() {
  emulate -L zsh
  if [[ $(gdaas::os) == darwin ]]; then print macos; return; fi
  local f=${GDAAS_OS_RELEASE:-/etc/os-release} id like w
  if [[ ! -r $f ]]; then print unknown; return; fi
  id=$(sed -n 's/^ID=//p' $f | tr -d '"')
  like=$(sed -n 's/^ID_LIKE=//p' $f | tr -d '"')
  for w in $id ${=like}; do
    case $w in
      debian|ubuntu) print debian; return ;;
      arch|manjaro|endeavouros) print arch; return ;;
      fedora|rhel|centos) print fedora; return ;;
    esac
  done
  print unknown
}

gdaas::pkg_manager() {
  emulate -L zsh
  case $(gdaas::distro) in
    macos) print brew ;;
    debian) print apt ;;
    arch) print pacman ;;
    fedora) print dnf ;;
    *) print none ;;
  esac
}

# True when we can run commands as root: already root, passwordless sudo, or
# sudo with a terminal to ask for the password.
gdaas::has_sudo() {
  emulate -L zsh
  (( EUID == 0 )) && return 0
  (( $+commands[sudo] )) || return 1
  [[ -t 0 ]] && return 0
  sudo -n true 2>/dev/null
}

gdaas::sudo() {
  emulate -L zsh
  if (( EUID == 0 )); then "$@"; else sudo "$@"; fi
}

gdaas::has_desktop() {
  [[ $(gdaas::os) == darwin ]] && return 0
  [[ -n ${DISPLAY:-}${WAYLAND_DISPLAY:-} ]]
}

gdaas::online() {
  emulate -L zsh
  [[ ${GDAAS_OFFLINE:-0} == 1 ]] && return 1
  curl -fsI --max-time ${GDAAS_ONLINE_TIMEOUT:-3} https://github.com >/dev/null 2>&1
}
