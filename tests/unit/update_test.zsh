test_update_refuses_offline() {
  local out st=0
  out=$(GDAAS_OFFLINE=1 zsh $GDAAS_ROOT/bin/gdaas update 2>&1) || st=$?
  assert_eq 1 $st
  assert_contains 'offline' "$out"
}

test_update_rejects_unknown_flag() {
  local out st=0
  out=$(zsh $GDAAS_ROOT/bin/gdaas update --nope 2>&1) || st=$?
  assert_eq 2 $st
  assert_contains 'unknown option' "$out"
  st=0
  out=$(zsh $GDAAS_ROOT/bin/gdaas update --self --nope 2>&1) || st=$?
  assert_eq 2 $st
  assert_contains 'unknown option' "$out"
}

test_self_update_pulls_repo() {
  # a clone of a local "origin" stands in for ~/.gdaas
  git init -q -b main $HOME/origin
  git -C $HOME/origin -c user.email=t@t -c user.name=t commit -q --allow-empty -m one
  git clone -q $HOME/origin $HOME/clone
  git -C $HOME/origin -c user.email=t@t -c user.name=t commit -q --allow-empty -m two
  source $GDAAS_ROOT/lib/core.zsh; source $GDAAS_ROOT/lib/ui.zsh; source $GDAAS_ROOT/lib/os.zsh
  source $GDAAS_ROOT/lib/cmd/update.zsh
  mkdir -p -- $GDAAS_STATE
  GDAAS_ROOT=$HOME/clone update::self
  assert_eq two "$(git -C $HOME/clone log -1 --format=%s)"
}

test_self_update_skips_dirty_repo() {
  git init -q -b main $HOME/origin
  git -C $HOME/origin -c user.email=t@t -c user.name=t commit -q --allow-empty -m one
  git clone -q $HOME/origin $HOME/clone
  git -C $HOME/origin -c user.email=t@t -c user.name=t commit -q --allow-empty -m two
  print dirty > $HOME/clone/untracked.txt
  source $GDAAS_ROOT/lib/core.zsh; source $GDAAS_ROOT/lib/ui.zsh; source $GDAAS_ROOT/lib/os.zsh
  source $GDAAS_ROOT/lib/cmd/update.zsh
  mkdir -p -- $GDAAS_STATE
  local out
  out=$(GDAAS_ROOT=$HOME/clone update::self 2>&1)
  assert_contains 'local changes' "$out"
  assert_eq one "$(git -C $HOME/clone log -1 --format=%s)"
}

# An air-gapped install (offline marker, GDAAS_OFFLINE=1 exported by bin/gdaas)
# must leave offline mode once the network is back. curl is a stub: "online".
_update_from_offline_mode() { # <curl exit status>
  mkdir -p $HOME/stubs; print "#!/bin/sh\nexit $1" > $HOME/stubs/curl; chmod +x $HOME/stubs/curl
  path=($HOME/stubs $path)
  source $GDAAS_ROOT/lib/core.zsh; source $GDAAS_ROOT/lib/ui.zsh; source $GDAAS_ROOT/lib/os.zsh
  source $GDAAS_ROOT/lib/cmd/update.zsh
  mkdir -p -- $GDAAS_STATE; : > $GDAAS_STATE/offline
  export GDAAS_OFFLINE=1
  update::self() { print -r -- "self GDAAS_OFFLINE=${GDAAS_OFFLINE:-}" >> $HOME/log }
  update::plugins() { print -r -- "plugins GDAAS_OFFLINE=${GDAAS_OFFLINE:-}" >> $HOME/log }
  zsh() { print -r -- "install GDAAS_OFFLINE=${GDAAS_OFFLINE:-} marker=${$(ls $GDAAS_STATE/offline 2>/dev/null):+yes}" >> $HOME/log }
  cmd::update >/dev/null 2>&1
}

test_update_leaves_offline_mode_when_online() {
  assert_ok _update_from_offline_mode 0
  assert_eq $'self GDAAS_OFFLINE=\nplugins GDAAS_OFFLINE=\ninstall GDAAS_OFFLINE= marker=' "$(<$HOME/log)"
  assert_fail test -e $GDAAS_STATE/offline
}

test_update_stays_offline_without_network() {
  assert_fail _update_from_offline_mode 7
  assert_file $GDAAS_STATE/offline
  assert_fail test -e $HOME/log
}
