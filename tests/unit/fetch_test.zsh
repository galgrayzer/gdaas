source $GDAAS_ROOT/lib/core.zsh
source $GDAAS_ROOT/lib/ui.zsh
source $GDAAS_ROOT/lib/os.zsh
source $GDAAS_ROOT/lib/tools.zsh
source $GDAAS_ROOT/lib/fetch.zsh
typeset -gA GDAAS_VERSION GDAAS_SHA256

# A fake release server on disk: $HOME/server/<repo>/releases/download/<tag>/<asset>
fake_release() { # <tool> <kind> <asset> — builds an archive containing bin "hello-<tool>"
  local tool=$1 kind=$2 asset=$3 src=$HOME/src/$1
  mkdir -p $src/pkg/bin
  print '#!/bin/sh\necho hi' > $src/pkg/bin/hello-$tool; chmod +x $src/pkg/bin/hello-$tool
  local dir=$HOME/server/me/$tool/releases/download/v1.0
  mkdir -p $dir
  tar -czf $dir/$asset -C $src pkg
  GDAAS_TOOL[${tool}:repo]=me/$tool; GDAAS_TOOL[${tool}:tag]='v{v}'; GDAAS_TOOL[${tool}:bin]=hello-$tool
  GDAAS_TOOL[${tool}:kind]=$kind; GDAAS_TOOL[${tool}:linux-x86_64]=$asset
  GDAAS_VERSION[$tool]=1.0
  GDAAS_SHA256[$asset]=$(fetch::sha256 $dir/$asset)
  GDAAS_RELEASE_BASE=file://$HOME/server
}

test_expand_and_asset() {
  assert_eq fzf-1.2-linux "$(tools::expand 'fzf-{v}-linux' 1.2)"
  GDAAS_VERSION[fzf]=0.77.0
  assert_eq fzf-0.77.0-linux_arm64.tar.gz "$(tools::asset fzf linux-arm64)"
  assert_fail tools::asset fzf darwin-arm64
}

test_url_uses_tag_template() {
  GDAAS_VERSION[rg]=16.0.0
  assert_eq https://github.com/BurntSushi/ripgrep/releases/download/16.0.0/ripgrep-16.0.0-x86_64-unknown-linux-musl.tar.gz \
    "$(tools::url rg linux-x86_64)"
}

test_registry_covers_every_tool_on_both_linux_targets() {
  local t
  for t in $GDAAS_TOOLS font; do
    assert_ok test -n "${GDAAS_TOOL[${t}:linux-x86_64]}"
    assert_ok test -n "${GDAAS_TOOL[${t}:linux-arm64]}"
    assert_ok test -n "${GDAAS_TOOL[${t}:repo]}"
  done
}

test_install_bin_tool() {
  fake_release demo bin demo-linux.tar.gz
  fetch::install_tool demo linux-x86_64
  assert_eq hi "$($HOME/.local/bin/hello-demo)"
  assert_eq 1.0 "$(tools::installed_version demo)"
  GDAAS_UNAME_S=Linux
  assert_ok tools::is_current demo
}

test_install_tree_tool_links_bin() {
  fake_release big tree big-linux.tar.gz
  fetch::install_tool big linux-x86_64
  assert_ok test -L $HOME/.local/bin/hello-big
  assert_eq hi "$($HOME/.local/bin/hello-big)"
  assert_ok test -d $GDAAS_TOOLS_DIR/big/bin
}

test_install_raw_tool_copies_the_asset() {
  local dir=$HOME/server/me/rawt/releases/download/v1.0
  mkdir -p $dir
  print '#!/bin/sh\necho raw' > $dir/rawt-linux-amd64
  GDAAS_TOOL[rawt:repo]=me/rawt; GDAAS_TOOL[rawt:tag]='v{v}'; GDAAS_TOOL[rawt:bin]=rawt
  GDAAS_TOOL[rawt:kind]=raw; GDAAS_TOOL[rawt:linux-x86_64]=rawt-linux-amd64
  GDAAS_VERSION[rawt]=1.0
  GDAAS_SHA256[rawt-linux-amd64]=$(fetch::sha256 $dir/rawt-linux-amd64)
  GDAAS_RELEASE_BASE=file://$HOME/server
  fetch::install_tool rawt linux-x86_64
  assert_eq raw "$($HOME/.local/bin/rawt)"
  assert_eq 1.0 "$(tools::installed_version rawt)"
}

test_checksum_mismatch_is_rejected_and_removed() {
  fake_release bad bin bad-linux.tar.gz
  GDAAS_SHA256[bad-linux.tar.gz]=0000
  assert_fail fetch::install_tool bad linux-x86_64
  assert_fail test -e $GDAAS_CACHE/dl/bad-linux.tar.gz
  assert_fail test -e $HOME/.local/bin/hello-bad
}

test_offline_uses_cache_and_fails_without_it() {
  fake_release off bin off-linux.tar.gz
  GDAAS_OFFLINE=1
  assert_fail fetch::asset off linux-x86_64
  mkdir -p $GDAAS_CACHE/dl
  cp $HOME/server/me/off/releases/download/v1.0/off-linux.tar.gz $GDAAS_CACHE/dl/
  assert_eq $GDAAS_CACHE/dl/off-linux.tar.gz "$(fetch::asset off linux-x86_64)"
}

test_missing_tools_respects_skip() {
  PATH=/usr/bin:/bin
  GDAAS_SKIP_TOOLS=(gum)
  gdaas::missing_tools
  assert_ok test $reply[(Ie)nvim] -gt 0
  assert_eq 0 $reply[(Ie)gum]
}
