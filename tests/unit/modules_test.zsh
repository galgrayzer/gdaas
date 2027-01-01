M=$GDAAS_ROOT/modules

stub_bin() {
  mkdir -p $HOME/stubs
  local b
  for b in "$@"; do print '#!/bin/sh' > $HOME/stubs/$b; chmod +x $HOME/stubs/$b; done
}

# Runs zsh with only stubs + system dirs on PATH and a fake zinit that logs calls.
run() {
  PATH=$HOME/stubs:/usr/bin:/bin zsh -fc "
    zinit() { print -r -- \"zinit \$*\" >> $HOME/zinit.log }
    GDAAS_DISTRO=${GDAAS_DISTRO:-debian}
    $1"
}

test_aliases_follow_installed_tools() {
  stub_bin bat nvim
  assert_eq $'cat=bat\nvim=nvim\nno-l' "$(run "source $M/aliases.zsh; alias cat; alias vim; alias l || print no-l")"
}

test_eza_aliases_when_present() {
  stub_bin eza
  assert_eq "l='eza --icons --group-directories-first --tree --level 1'" "$(run "source $M/aliases.zsh; alias l")"
}

test_git_aliases_and_lazygit() {
  assert_eq $'gp=\'git push origin HEAD\'\nno-lg' "$(run "source $M/git.zsh; alias gp; alias lg || print no-lg")"
  stub_bin lazygit
  assert_eq 'lg=lazygit' "$(run "source $M/git.zsh; alias lg")"
}

test_history_options() {
  assert_eq $'5000\non' "$(run "source $M/history.zsh; print \$HISTSIZE; [[ -o sharehistory ]] && print on")"
}

test_history_keeps_a_histfile_set_before() {
  assert_eq $HOME/.zsh_history "$(run "source $M/history.zsh; print -r -- \$HISTFILE")"
  assert_eq $HOME/zd/.zsh_history "$(run "ZDOTDIR=$HOME/zd; source $M/history.zsh; print -r -- \$HISTFILE")"
  assert_eq $HOME/mine "$(run "HISTFILE=$HOME/mine; source $M/history.zsh; print -r -- \$HISTFILE")"
}

test_keybindings() {
  assert_eq '"^P" history-search-backward' "$(run "source $M/keybindings.zsh; bindkey '^p'")"
}

test_omz_skips_plugins_for_other_distros() {
  run "GDAAS_OMZ_PLUGINS=(git archlinux); source $M/omz.zsh"
  assert_eq $'zinit snippet OMZL::git.zsh\nzinit snippet OMZP::git' "$(<$HOME/zinit.log)"
}

test_omz_loads_archlinux_on_arch() {
  GDAAS_DISTRO=arch run "GDAAS_OMZ_PLUGINS=(archlinux); source $M/omz.zsh"
  assert_contains 'OMZP::archlinux' "$(<$HOME/zinit.log)"
}

test_widgets_order_and_fzf_tab_needs_fzf() {
  run "source $M/widgets.zsh"
  assert_eq $'zinit light zsh-users/zsh-autosuggestions\nzinit light zsh-users/zsh-syntax-highlighting' "$(<$HOME/zinit.log)"
  rm $HOME/zinit.log; stub_bin fzf
  run "source $M/widgets.zsh"
  assert_eq 'zinit light Aloxaf/fzf-tab' "${${(f)$(<$HOME/zinit.log)}[1]}"
}

test_zinit_modules_fail_without_zinit() {
  assert_fail zsh -fc "source $M/omz.zsh"
  assert_fail zsh -fc "source $M/widgets.zsh"
}

# Bug found by e2e: `zsh -ic cmd` without a terminal printed
# "(eval):1: can't change option: zle" from fzf's shell integration.
test_tools_skips_fzf_integration_without_zle() {
  mkdir -p $HOME/stubs
  print -rl '#!/bin/sh' 'echo "print FZF-SOURCED"' > $HOME/stubs/fzf; chmod +x $HOME/stubs/fzf
  # Interactive but stdin is not a terminal: zle is "on" yet unusable.
  assert_eq '' "$(PATH=$HOME/stubs:/usr/bin:/bin zsh -fic "source $M/tools.zsh" </dev/null 2>&1)"
}

# pty_zsh <script> — run `zsh -fic <script>` on a pseudo-terminal; prints its
# output, or returns 2 when no `script` command can provide one.
pty_zsh() {
  local z=${commands[zsh]}
  if script --version 2>/dev/null | grep -q util-linux; then
    script -qec "$z -fic ${(q)1}" /dev/null </dev/null
  elif (( $+commands[script] )); then
    script -q /dev/null $z -fic "$1" </dev/null
  else
    return 2
  fi
}

# Review finding: p10k instant prompt points stdin at /dev/null while the
# shell starts, so a `-t 0` guard dropped fzf's widgets in real terminals.
test_tools_loads_fzf_integration_on_a_terminal_with_stdin_redirected() {
  mkdir -p $HOME/stubs
  print -rl '#!/bin/sh' 'echo "print FZF-SOURCED"' > $HOME/stubs/fzf; chmod +x $HOME/stubs/fzf
  local out st=0
  out=$(PATH=$HOME/stubs:/usr/bin:/bin pty_zsh "exec 0</dev/null; source $M/tools.zsh") || st=$?
  if (( st == 2 )); then print -u2 "skipped: no script(1) for a pty"; return 0; fi
  assert_contains FZF-SOURCED "$out"
}

# Offline (bundle install) without gitstatusd, p10k's first prompt printed
# "gitstatus failed to initialize" in every shell.
test_prompt_disables_gitstatus_offline_without_gitstatusd() {
  local p='GDAAS_PROMPT=p10k; ZINIT_HOME=$HOME/.local/share/zinit/zinit.git'
  local show="source $M/prompt.zsh; "'print -r -- ${POWERLEVEL9K_DISABLE_GITSTATUS:-unset}'
  assert_eq true "$(run "$p; GDAAS_OFFLINE=1; $show")"
  assert_eq unset "$(run "$p; $show")"
  mkdir -p $HOME/.local/share/zinit/plugins/romkatv---powerlevel10k/gitstatus/usrbin
  : > $HOME/.local/share/zinit/plugins/romkatv---powerlevel10k/gitstatus/usrbin/gitstatusd-linux-x86_64
  assert_eq unset "$(run "$p; GDAAS_OFFLINE=1; $show")"
}

# compaudit flags group/other-writable fpath dirs (CI runners, shared servers,
# Intel Homebrew); plain compinit then prompts, or aborts without a tty.
test_completion_skips_insecure_fpath_dirs_silently() {
  local d=$HOME/insecure-fpath
  mkdir -p $d; print '#compdef foo' > $d/_foo; chmod 777 $d
  local out
  out=$(run "fpath=($d \$fpath); source $M/completion.zsh; print -r -- compdef=\$+functions[compdef]" 2>&1)
  assert_contains compdef=1 "$out"
  [[ $out != *aborted* && $out != *insecure* && $out != *"can't open terminal"* ]] || { print -u2 "unexpected compinit output: $out"; return 1; }
}

test_dirs_changes_directory_without_cd() {
  assert_eq $'autocd autopushd pushdignoredups pushdminus' \
    "$(run "source $M/dirs.zsh; for o in autocd autopushd pushdignoredups pushdminus; do [[ -o \$o ]] && print -n \"\$o \"; done" | sed 's/ $//')"
  assert_eq $'-=\'cd -\'\n...=\'cd ../..\'\n....=\'cd ../../..\'' "$(run "source $M/dirs.zsh; alias -- -; alias ...; alias ....")"
}

# autocd runs in interactive shells only; `..` alone must land in the parent.
test_dirs_autocd_and_dash_in_an_interactive_shell() {
  mkdir -p $HOME/a/b/c
  assert_eq $'/a/b\n/a/b/c\n/a' "$(PATH=/usr/bin:/bin zsh -fi 2>/dev/null <<EOS
source $M/dirs.zsh
cd $HOME/a/b/c
..
print -r -- \${PWD#\$HOME}
- >/dev/null
print -r -- \${PWD#\$HOME}
...
print -r -- \${PWD#\$HOME}
EOS
)"
}

# compinit -C may reuse a dump from before completions/_gdaas existed, so the
# module registers it with compdef itself.
test_completion_registers_gdaas() {
  assert_eq _gdaas "$(run "GDAAS_ROOT=$GDAAS_ROOT; source $M/completion.zsh; print -r -- \${_comps[gdaas]}" 2>/dev/null)"
  assert_ok zsh -n $GDAAS_ROOT/completions/_gdaas
}

# Drive real <Tab> completion in a pty: subcommands, link names, options.
test_gdaas_completion_candidates() {
  zmodload zsh/zpty
  complete() { # <line> → screen text after two tabs
    local out= chunk; integer i
    zpty gc "GDAAS_ROOT=$GDAAS_ROOT TERM=dumb zsh -f -i"
    zpty -w gc "PS1='> '; fpath=($GDAAS_ROOT/completions \$fpath); autoload -Uz compinit; compinit -u -D; compdef _gdaas gdaas; zstyle ':completion:*' list-prompt ''; LISTMAX=0"
    sleep 0.5; while zpty -rt gc chunk 2>/dev/null; do :; done
    zpty -w -n gc "$1"$'\t'; sleep 0.5; zpty -w -n gc $'\t'; sleep 1
    for i in {1..20}; do zpty -rt gc chunk 2>/dev/null && out+=$chunk || sleep 0.05; done
    zpty -d gc
    print -r -- $out
  }
  local o
  o=$(complete 'gdaas ');           assert_contains doctor "$o"; assert_contains unlink "$o"
  o=$(complete 'gdaas link ');      assert_contains claude "$o"; assert_contains gitconfig "$o"
  o=$(complete 'gdaas update --');  assert_contains --plugins "$o"
  o=$(complete 'gdaas bundle --target '); assert_contains linux-arm64 "$o"
}
