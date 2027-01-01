source $GDAAS_ROOT/lib/os.zsh

os_release() { GDAAS_OS_RELEASE=$HOME/os-release; print -l "$@" > $GDAAS_OS_RELEASE }

test_target_linux_aarch64() {
  GDAAS_UNAME_S=Linux; GDAAS_UNAME_M=aarch64
  assert_eq linux-arm64 "$(gdaas::target)"
}

test_target_darwin_x86_64() {
  GDAAS_UNAME_S=Darwin; GDAAS_UNAME_M=x86_64
  assert_eq darwin-x86_64 "$(gdaas::target)"
}

test_target_linux_amd64() {
  GDAAS_UNAME_S=Linux; GDAAS_UNAME_M=amd64
  assert_eq linux-x86_64 "$(gdaas::target)"
}

test_ubuntu_is_debian_with_apt() {
  GDAAS_UNAME_S=Linux; os_release 'ID=ubuntu' 'ID_LIKE=debian'
  assert_eq debian "$(gdaas::distro)"
  assert_eq apt "$(gdaas::pkg_manager)"
}

test_arch_uses_pacman() {
  GDAAS_UNAME_S=Linux; os_release 'ID=arch'
  assert_eq arch "$(gdaas::distro)"
  assert_eq pacman "$(gdaas::pkg_manager)"
}

test_quoted_fedora_uses_dnf() {
  GDAAS_UNAME_S=Linux; os_release 'ID="fedora"'
  assert_eq fedora "$(gdaas::distro)"
  assert_eq dnf "$(gdaas::pkg_manager)"
}

test_rocky_falls_back_to_id_like() {
  GDAAS_UNAME_S=Linux; os_release 'ID="rocky"' 'ID_LIKE="rhel centos fedora"'
  assert_eq fedora "$(gdaas::distro)"
}

test_unknown_distro_has_no_pkg_manager() {
  GDAAS_UNAME_S=Linux; os_release 'ID=alpine'
  assert_eq unknown "$(gdaas::distro)"
  assert_eq none "$(gdaas::pkg_manager)"
}

test_macos_uses_brew() {
  GDAAS_UNAME_S=Darwin
  assert_eq macos "$(gdaas::distro)"
  assert_eq brew "$(gdaas::pkg_manager)"
}

test_desktop_detection() {
  GDAAS_UNAME_S=Linux; unset DISPLAY WAYLAND_DISPLAY
  assert_fail gdaas::has_desktop
  DISPLAY=:0
  assert_ok gdaas::has_desktop
  GDAAS_UNAME_S=Darwin; unset DISPLAY
  assert_ok gdaas::has_desktop
}

test_offline_flag_short_circuits_online_check() {
  GDAAS_OFFLINE=1
  assert_fail gdaas::online
}
