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
