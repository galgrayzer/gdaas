source $GDAAS_ROOT/lib/core.zsh
gdaas::require ui os tools versions fetch zinit zshrc bundle

fake_bundle() { # <target> → $HOME/b/gdaas-bundle-<target>
  local b=$HOME/b/gdaas-bundle-$1
  mkdir -p $b/dl $b/zinit/zinit.git $b/zinit/plugins/p $b/nvim-data/lazy/lazy.nvim
  print $1 > $b/TARGET
  cp -R $GDAAS_ROOT $b/gdaas
  print x > $b/zinit/zinit.git/zinit.zsh
  print y > $b/nvim-data/lazy/lazy.nvim/init.lua
  print -r -- $b
}

test_use_rejects_other_target() {
  GDAAS_UNAME_S=Linux; GDAAS_UNAME_M=x86_64
  local b=$(fake_bundle linux-arm64)
  assert_fail bundle::use $b
}

test_use_installs_repo_data_and_offline_mode() {
  GDAAS_UNAME_S=Linux; GDAAS_UNAME_M=x86_64
  local b=$(fake_bundle linux-x86_64)
  bundle::use $b
  assert_eq 1 $GDAAS_OFFLINE
  assert_eq $b $GDAAS_CACHE
  assert_eq $HOME/.gdaas $GDAAS_ROOT
  assert_file $HOME/.gdaas/init.zsh
  assert_file $HOME/.local/share/zinit/zinit.git/zinit.zsh
  assert_file $HOME/.local/share/nvim/lazy/lazy.nvim/init.lua
  assert_file $HOME/.local/state/gdaas/offline
  assert_contains 'gdaas/init.zsh' "$(<$HOME/.zshrc)"
}

test_use_accepts_tarball() {
  GDAAS_UNAME_S=Linux; GDAAS_UNAME_M=x86_64
  local b=$(fake_bundle linux-x86_64)
  tar -czf $HOME/bundle.tar.gz -C ${b:h} ${b:t}
  rm -rf $b
  bundle::use $HOME/bundle.tar.gz
  assert_file $HOME/.gdaas/init.zsh
}

test_strip_native_removes_arch_specific_files() {
  local d=$HOME/nvim-data
  mkdir -p $d/mason/bin $d/site/parser $d/lazy/x/build
  print > $d/site/parser/lua.so; print > $d/lazy/x/build/lib.dylib; print > $d/lazy/x/keep.lua
  bundle::strip_native $d
  assert_fail test -e $d/mason
  assert_fail test -e $d/site/parser/lua.so
  assert_fail test -e $d/lazy/x/build/lib.dylib
  assert_file $d/lazy/x/keep.lua
}

# The bundle ships a clone of HEAD, so its neovim plugins must come from HEAD's
# lazy-lock.json, not from uncommitted changes in the working tree.
test_build_restores_nvim_plugins_from_the_shipped_clone() {
  local repo=$HOME/repo
  mkdir -p $repo/config/nvim $HOME/stubs
  git init -q $repo
  print committed > $repo/config/nvim/lazy-lock.json
  git -C $repo add -A; git -C $repo -c user.name=t -c user.email=t@t commit -qm one
  print dirty > $repo/config/nvim/lazy-lock.json
  print '#!/bin/sh' > $HOME/stubs/nvim; chmod +x $HOME/stubs/nvim; path=($HOME/stubs $path)
  gdaas::online() { return 0 }
  gdaas::target() { print linux-x86_64 }
  fetch::asset() { return 0 }
  ui::spin() { shift; if [[ $1 == env ]]; then mkdir -p $work/data/zinit; else "$@"; fi }
  bundle::nvim_restore() { cp $1/cfg/nvim/lazy-lock.json $HOME/seen; mkdir -p $1/ndata/nvim }
  GDAAS_ROOT=$repo bundle::build linux-x86_64 $HOME/out.tar.gz >/dev/null 2>&1
  assert_eq committed "$(<$HOME/seen)"
  assert_file $HOME/out.tar.gz
}

# zinit installs completions as absolute links into the plugin directory; in a
# bundle they point into the builder's deleted temp dir.
test_use_repoints_completion_links() {
  GDAAS_UNAME_S=Linux; GDAAS_UNAME_M=x86_64
  local b=$(fake_bundle linux-x86_64)
  mkdir -p $b/zinit/plugins/zsh-users---zsh-completions/src $b/zinit/completions
  print '#compdef ab' > $b/zinit/plugins/zsh-users---zsh-completions/src/_ab
  ln -s /tmp/builder-gone/data/zinit/plugins/zsh-users---zsh-completions/src/_ab $b/zinit/completions/_ab
  ln -s /usr/share/zsh/functions/_other $b/zinit/completions/_other
  print '#compdef zinit' > $b/zinit/zinit.git/_zinit
  mkdir -p $b/zinit/plugins/_local---zinit
  ln -s /tmp/builder-gone/data/zinit/zinit.git/_zinit $b/zinit/plugins/_local---zinit/_zinit
  ln -s /tmp/builder-gone/data/zinit/plugins/_local---zinit/_zinit $b/zinit/completions/_zinit
  bundle::use $b >/dev/null
  local c=$HOME/.local/share/zinit/completions
  assert_eq $HOME/.local/share/zinit/plugins/zsh-users---zsh-completions/src/_ab "$(readlink $c/_ab)"
  assert_eq '#compdef ab' "$(<$c/_ab)"
  assert_eq '#compdef zinit' "$(<$c/_zinit)"
  assert_eq /usr/share/zsh/functions/_other "$(readlink $c/_other)"
}
