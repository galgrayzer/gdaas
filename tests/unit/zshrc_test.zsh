source $GDAAS_ROOT/lib/zshrc.zsh

test_creates_zshrc() {
  gdaas::ensure_zshrc
  assert_contains 'source ~/.gdaas/init.zsh' "$(<$HOME/.zshrc)"
}

test_prepends_once_with_backup() {
  print 'export MINE=1' > $HOME/.zshrc
  gdaas::ensure_zshrc; gdaas::ensure_zshrc
  local -a lines=("${(@f)$(<$HOME/.zshrc)}")
  assert_eq 'source ~/.gdaas/init.zsh' "$lines[2]"
  assert_eq 'export MINE=1' "$lines[-1]"
  assert_eq 1 ${#${(M)lines:#*gdaas/init.zsh*}}
  assert_eq 'export MINE=1' "$(<$HOME/.zshrc.gdaas-bak)"
}

# stow, chezmoi, home-manager: .zshrc is a link into a dotfiles repo. It must
# stay a link, and the file it points to keeps its inode and mode.
test_symlinked_zshrc_is_written_through() {
  zmodload -F zsh/stat b:zstat
  mkdir -p $HOME/dots
  print 'export MINE=1' > $HOME/dots/zshrc; chmod 644 $HOME/dots/zshrc
  ln -s dots/zshrc $HOME/.zshrc
  local -a before after
  zstat -A before +inode $HOME/dots/zshrc
  gdaas::ensure_zshrc
  assert_ok test -L $HOME/.zshrc
  zstat -A after +inode $HOME/dots/zshrc
  assert_eq $before[1] $after[1] inode
  assert_eq 644 "$(zstat +mode -o $HOME/dots/zshrc | tail -c 4)" mode
  assert_contains 'source ~/.gdaas/init.zsh' "$(<$HOME/dots/zshrc)"
  assert_eq 'export MINE=1' "${${(@f)$(<$HOME/dots/zshrc)}[-1]}"
  assert_eq 'export MINE=1' "$(<$HOME/.zshrc.gdaas-bak)"
}

test_keeps_trailing_content_exactly() {
  print -n $'a\n\n\nb' > $HOME/.zshrc
  gdaas::ensure_zshrc
  assert_eq $'a\n\n\nb' "$(tail -c 5 $HOME/.zshrc)"
}

# install.sh honours GDAAS_DIR; the .zshrc line must point there.
test_custom_dir_goes_into_the_source_line() {
  gdaas::ensure_zshrc $HOME/tools/gdaas
  gdaas::ensure_zshrc $HOME/tools/gdaas
  assert_eq 1 $(grep -cxF 'source ~/tools/gdaas/init.zsh' $HOME/.zshrc)
}
