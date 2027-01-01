#!/usr/bin/env bash
# End-to-end install in clean containers.
#   tests/e2e.sh ubuntu|debian|arch|fedora   full install as a sudo user
#   tests/e2e.sh nosudo                      Ubuntu, user without sudo
#   tests/e2e.sh airgap                      build a bundle online, install with --network none
# Optional second argument: docker platform, e.g. linux/arm64.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
case=${1:?usage: tests/e2e.sh <ubuntu|debian|arch|fedora|nosudo|airgap> [platform]}
# Always pass a platform: a bare image tag follows whichever platform was
# pulled last, so a run for another platform would silently switch it.
plat=${2:-linux/$(docker version --format '{{.Server.Arch}}')}

image() {
  case $1 in
    ubuntu|nosudo|airgap) echo ubuntu:24.04 ;;
    debian) echo debian:12 ;;
    arch) echo archlinux:latest ;;
    fedora) echo fedora:41 ;;
    *) echo "unknown case: $1" >&2; exit 2 ;;
  esac
}
img=$(image "$case")
# The archlinux image is x86_64 only.
[[ $case == arch && -z ${2:-} ]] && plat=linux/amd64
platform=(--platform "$plat")

# Root-side setup: zsh, git, curl, sudo, and a user "t" (with or without sudo).
prep='
  set -e
  if command -v apt-get >/dev/null; then apt-get update -q >/dev/null && DEBIAN_FRONTEND=noninteractive apt-get install -yq zsh git curl sudo ca-certificates >/dev/null;
  elif command -v pacman >/dev/null;
    # The pacman download sandbox needs seccomp, which qemu emulation lacks.
    then sed -i "s/^#DisableSandbox/DisableSandbox/" /etc/pacman.conf
    grep -q "^DisableSandbox" /etc/pacman.conf || sed -i "/^\[options\]/a DisableSandbox" /etc/pacman.conf
    pacman -Syu --noconfirm --needed zsh git curl sudo >/dev/null;
  elif command -v dnf >/dev/null; then dnf install -yq zsh git curl sudo util-linux shadow-utils >/dev/null; fi
  useradd -m -s /bin/zsh t
  if [ "$WITH_SUDO" = 1 ]; then echo "t ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/t; fi
'

log=$(mktemp)
out=$(mktemp -d)
cleanup() {
  rm -rf "$log" "$out"
  docker rm -f "gdaas-e2e-$$" "gdaas-e2e-$$-off" >/dev/null 2>&1 || true
  docker rmi "gdaas-e2e-$$" "gdaas-e2e-$$-off" >/dev/null 2>&1 || true
}
trap cleanup EXIT

# as_t [env assignments] [inside.zsh args] — the command run as user t.
as_t() { echo "su - t -c 'LANG=C.UTF-8 ${1:-} zsh /src/tests/e2e/inside.zsh ${2:-}'"; }

start=$SECONDS
if [[ $case == airgap ]]; then
  # 1. Build the bundle in an online container (gdaas installs nvim there itself).
  chmod 777 "$out"
  docker run --rm "${platform[@]}" -e WITH_SUDO=1 -v "$ROOT:/src:ro" -v "$out:/out" "$img" \
    sh -c "$prep $(as_t GDAAS_BUNDLE_OUT=/out/bundle.tar.gz --bundle)" 2>&1 | tee "$log" || true
  grep -q E2E-BUNDLE-OK "$log" || { echo "e2e $case: bundle build FAILED"; exit 1; }
  # 2. Install it with no network at all. zsh and git must already be in the
  #    image, so prep runs in a first container that we commit.
  docker run "${platform[@]}" --name "gdaas-e2e-$$" -e WITH_SUDO=0 "$img" sh -c "$prep" >/dev/null
  docker commit "gdaas-e2e-$$" "gdaas-e2e-$$" >/dev/null
  docker run --name "gdaas-e2e-$$-off" "${platform[@]}" --network none -v "$ROOT:/src:ro" -v "$out:/out:ro" "gdaas-e2e-$$" \
    sh -c "$(as_t GDAAS_BUNDLE=/out/bundle.tar.gz)" 2>&1 | tee "$log" || true
  # 3. The network comes back: `gdaas update` must leave offline mode.
  if grep -q E2E-OK "$log"; then
    docker commit "gdaas-e2e-$$-off" "gdaas-e2e-$$-off" >/dev/null
    back=$(mktemp)
    docker run --rm "${platform[@]}" "gdaas-e2e-$$-off" su - t -c '
      zsh ~/.gdaas/bin/gdaas update --plugins >/dev/null 2>&1; st=$?
      [ ! -e ~/.local/state/gdaas/offline ] || { echo "UPDATE kept the offline marker (status $st)"; exit 1; }
      zsh ~/.gdaas/bin/gdaas doctor 2>&1 | grep -q "offline mode" && { echo "DOCTOR still in offline mode"; exit 1; }
      [ $st = 0 ] || { echo "UPDATE failed ($st)"; exit 1; }
      echo UPDATE-ONLINE-OK' 2>&1 | tee "$back" || true
    grep -q UPDATE-ONLINE-OK "$back" || { rm -f "$back"; echo "e2e $case: update after the network came back FAILED"; exit 1; }
    rm -f "$back"
  fi
else
  sudo=1; [[ $case == nosudo ]] && sudo=0
  docker run --rm "${platform[@]}" -e WITH_SUDO=$sudo -v "$ROOT:/src:ro" "$img" \
    sh -c "$prep $(as_t)" 2>&1 | tee "$log" || true
fi
grep -q E2E-OK "$log" || { echo "e2e $case: FAILED ($((SECONDS - start))s)"; exit 1; }
# The pty prompt check (inside.zsh) must have run where `script` is known to exist.
case $case in ubuntu|nosudo|airgap) grep -q PTY-OK "$log" || { echo "e2e $case: pty prompt check did not run"; exit 1; } ;; esac
echo "e2e $case: passed ($((SECONDS - start))s)"
