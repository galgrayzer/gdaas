source $GDAAS_ROOT/lib/ui.zsh

test_color_off_when_forced() {
  assert_eq 0 $UI_COLOR
  assert_eq '' "${UI[red]}"
}

test_repeat() {
  assert_eq '───' "$(ui::repeat ─ 3)"
  assert_eq '' "$(ui::repeat x 0)"
}

test_bar_half() { assert_eq '█████░░░░░' "$(ui::bar 50 10)" }

test_bar_clamps_over_100() { assert_eq '████' "$(ui::bar 150 4)" }

test_step_line() {
  setopt extended_glob
  # name padded to 14, version padded to 10
  assert_eq ' ✓ nvim           0.13.0     ~/.local/bin' "$(ui::step ok nvim 0.13.0 '~/.local/bin')"
  local failed=$(ui::step fail eza)
  assert_eq ' ✗ eza' "${failed%%[[:space:]]#}"
}

test_box_has_min_width_40() {
  local -a lines=("${(@f)$(ui::box GDaaS hello)}")
  assert_eq 3 $#lines
  assert_eq 42 ${#lines[1]}
  assert_eq 42 ${#lines[2]}
  assert_eq 42 ${#lines[3]}
  assert_contains '╭─ GDaaS ─' "$lines[1]"
  assert_contains '│ hello ' "$lines[2]"
}

test_box_grows_for_long_lines() {
  local -a lines=("${(@f)$(ui::box T "$(ui::repeat x 50)")}")
  assert_eq 54 ${#lines[2]}
  assert_eq 54 ${#lines[1]}
}

test_table_aligns_columns() {
  local -a lines=("${(@f)$(ui::table $'a\tbb' $'ccc\td')}")
  assert_eq ' a    bb' "$lines[1]"
  assert_eq ' ccc  d' "$lines[2]"
}

test_spin_returns_status_and_logs_output() {
  GDAAS_LOG=$HOME/log
  local st=0
  ui::spin work sh -c 'echo hi; exit 3' || st=$?
  assert_eq 3 $st
  assert_eq hi "$(<$GDAAS_LOG)"
}

test_warn_goes_to_stderr() {
  assert_eq '' "$(ui::warn careful 2>/dev/null)"
  assert_eq '⚠ careful' "$(ui::warn careful 2>&1)"
}

test_sources_without_short_loops() {
  assert_eq ok "$(zsh -fc 'unsetopt short_loops short_repeat; source $GDAAS_ROOT/lib/ui.zsh && print ok')"
}

test_bar_clamps_negative() { assert_eq '░░░░' "$(ui::bar -5 4)" }
