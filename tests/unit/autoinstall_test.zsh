source $GDAAS_ROOT/lib/core.zsh
source $GDAAS_ROOT/lib/os.zsh
source $GDAAS_ROOT/lib/autoinstall.zsh

test_disabled_by_setting() {
  GDAAS_AUTO_INSTALL=0
  assert_fail gdaas::should_auto_install
}

test_not_after_first_attempt() {
  GDAAS_AUTO_INSTALL=1
  mkdir -p $GDAAS_STATE; touch $GDAAS_STATE/auto-install-done
  assert_fail gdaas::should_auto_install
}

test_not_when_already_installed() {
  GDAAS_AUTO_INSTALL=1
  mkdir -p $GDAAS_STATE; touch $GDAAS_STATE/installed
  assert_fail gdaas::should_auto_install
}

test_not_in_non_interactive_shell() {
  GDAAS_AUTO_INSTALL=1
  assert_fail gdaas::should_auto_install
}

test_offline_prints_hint_and_marks_attempt() {
  GDAAS_AUTO_INSTALL=1; GDAAS_OFFLINE=1
  gdaas::should_auto_install() { return 0 }
  local out=$(gdaas::auto_install 2>&1)
  assert_contains 'gdaas install --from' "$out"
  assert_file $GDAAS_STATE/auto-install-done
}

test_failed_install_still_returns_zero_and_prints_hint() {
  GDAAS_AUTO_INSTALL=1
  gdaas::should_auto_install() { return 0 }
  gdaas::online() { return 0 }
  zsh() { return 7 }
  local out st=0
  out=$(gdaas::auto_install 2>&1) || st=$?
  assert_eq 0 $st
  assert_contains "run 'gdaas doctor' any time" "$out"
}

test_unwritable_state_dir_skips_quietly() {
  GDAAS_AUTO_INSTALL=1
  gdaas::should_auto_install() { return 0 }
  gdaas::online() { print ONLINE-CHECKED }
  mkdir -p $GDAAS_STATE; chmod 555 $GDAAS_STATE
  local st=0
  gdaas::auto_install >/dev/null 2>&1 || st=$?
  chmod 755 $GDAAS_STATE
  assert_eq 0 $st
  assert_eq '' "$(gdaas::auto_install 2>&1 >/dev/null | grep -c 'Permission denied\|permission denied' | grep -v '^0$')"
}
