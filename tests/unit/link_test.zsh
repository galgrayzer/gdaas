source $GDAAS_ROOT/lib/ui.zsh
source $GDAAS_ROOT/lib/link.zsh

repo_file() { mkdir -p $HOME/repo; print new > $HOME/repo/f }

test_apply_creates_link_and_parent_dirs() {
  repo_file
  link::apply $HOME/repo/f $HOME/.conf/deep/f
  assert_eq linked "$(link::status $HOME/repo/f $HOME/.conf/deep/f)"
  assert_eq new "$(<$HOME/.conf/deep/f)"
}

test_apply_backs_up_existing_file() {
  repo_file; print old > $HOME/f
  link::apply $HOME/repo/f $HOME/f
  assert_eq old "$(<$HOME/f.gdaas-bak)"
  assert_eq new "$(<$HOME/f)"
}

test_apply_is_idempotent() {
  repo_file
  link::apply $HOME/repo/f $HOME/f
  link::apply $HOME/repo/f $HOME/f
  assert_fail test -e $HOME/f.gdaas-bak
}

test_apply_refuses_when_backup_exists() {
  repo_file; print old > $HOME/f; print older > $HOME/f.gdaas-bak
  assert_fail link::apply $HOME/repo/f $HOME/f
  assert_eq old "$(<$HOME/f)"
}

test_apply_backs_up_directory() {
  mkdir -p $HOME/repo/nvim $HOME/.config/nvim
  print mine > $HOME/.config/nvim/init.lua
  link::apply $HOME/repo/nvim $HOME/.config/nvim
  assert_eq mine "$(<$HOME/.config/nvim.gdaas-bak/init.lua)"
  assert_eq linked "$(link::status $HOME/repo/nvim $HOME/.config/nvim)"
}

test_remove_restores_backup() {
  repo_file; print old > $HOME/f
  link::apply $HOME/repo/f $HOME/f
  link::remove $HOME/repo/f $HOME/f
  assert_eq old "$(<$HOME/f)"
  assert_fail test -e $HOME/f.gdaas-bak
}

test_remove_leaves_foreign_file_alone() {
  repo_file; print mine > $HOME/f
  link::remove $HOME/repo/f $HOME/f
  assert_eq mine "$(<$HOME/f)"
}

test_status_conflict_and_missing() {
  repo_file
  assert_eq missing "$(link::status $HOME/repo/f $HOME/f)"
  print mine > $HOME/f
  assert_eq conflict "$(link::status $HOME/repo/f $HOME/f)"
}

test_git_include_roundtrip() {
  unset GIT_CONFIG_GLOBAL
  print -l '[user]' $'\tname = me' > $HOME/.gitconfig
  link::git_include /x/gitconfig
  link::git_include /x/gitconfig
  assert_eq /x/gitconfig "$(git config --global --get-all include.path)"
  assert_eq linked "$(link::git_status /x/gitconfig)"
  link::git_uninclude /x/gitconfig
  assert_eq missing "$(link::git_status /x/gitconfig)"
  assert_eq me "$(git config --global user.name)"
}

# git before 2.30 (Ubuntu 20.04 has 2.25) has no --fixed-value. Regex
# characters in the path must match literally and leave similar paths alone.
test_git_uninclude_works_without_fixed_value() {
  unset GIT_CONFIG_GLOBAL
  local real=$(whence -p git)
  mkdir -p $HOME/oldgit
  print -r -- "#!/bin/sh
for a; do [ \"\$a\" = --fixed-value ] && { echo 'error: unknown option fixed-value' >&2; exit 129; }; done
exec $real \"\$@\"" > $HOME/oldgit/git
  chmod +x $HOME/oldgit/git
  link::git_include '/x/a.b+c/gitconfig'
  link::git_include '/x/aXbbc/gitconfig'
  PATH=$HOME/oldgit:$PATH link::git_uninclude '/x/a.b+c/gitconfig'
  assert_eq /x/aXbbc/gitconfig "$(git config --global --get-all include.path)"
}
