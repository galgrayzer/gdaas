#!/usr/bin/env zsh
# Runs inside a container as a normal user. /src is the repo (read-only).
#   inside.zsh            install (online, or from $GDAAS_BUNDLE) and check the result
#   inside.zsh --bundle   install online, then build a bundle into $GDAAS_BUNDLE_OUT
emulate -R zsh
setopt err_exit

# Bootstrap the way a user does (install.sh), from a local snapshot of /src:
# /src may be a git worktree (its .git points outside the mount) or have
# uncommitted changes, so the working tree becomes one commit of a plain repo.
gdaas_copy() {
  cp -R /src $HOME/src
  rm -rf $HOME/src/.git
  git -C $HOME/src init --quiet
  git -C $HOME/src add -A
  git -C $HOME/src -c user.name=e2e -c user.email=e2e@localhost commit --quiet -m snapshot
  GDAAS_REPO=file://$HOME/src zsh $HOME/src/install.sh
  git -C $HOME/.gdaas remote set-url origin https://github.com/galgrayzer/gdaas.git
}

if [[ ${1:-} == --bundle ]]; then
  gdaas_copy
  zsh $HOME/.gdaas/bin/gdaas install
  zsh $HOME/.gdaas/bin/gdaas bundle --target linux-$(uname -m | sed s/aarch64/arm64/) --out $GDAAS_BUNDLE_OUT
  print E2E-BUNDLE-OK
  exit 0
fi

if [[ -n ${GDAAS_BUNDLE:-} ]]; then
  # The air-gapped path is what a user does: unpack, run ./install.
  tmp=$(mktemp -d)
  tar -xzf $GDAAS_BUNDLE -C $tmp
  $tmp/gdaas-bundle-*/install
else
  gdaas_copy
  zsh $HOME/.gdaas/bin/gdaas install
fi
# doctor's exit status also counts a slow startup (under emulation it is), so
# check its tool and link rows instead. It runs outside a GDaaS shell here.
doctor=$(zsh $HOME/.gdaas/bin/gdaas doctor 2>&1) || true
print -r -- $doctor
[[ $doctor != *(missing|'not the pinned version'|'in the way')* ]] || { print "DOCTOR reports problems"; exit 1 }
# Installing must not touch the repo, or `gdaas update` refuses to pull.
dirty=$(git -C $HOME/.gdaas status --porcelain)
[[ -z $dirty ]] || { print "REPO DIRTY after install:\n$dirty"; exit 1 }
# zinit is at the commit pinned in lib/versions.zsh (shipped as is in bundles).
pin=$(zsh -fc 'source ~/.gdaas/lib/versions.zsh; print $GDAAS_ZINIT_REF')
head=$(git -C $HOME/.local/share/zinit/zinit.git rev-parse HEAD)
[[ $head == $pin ]] || { print "ZINIT at $head, pinned $pin"; exit 1 }
grep -qF 'source ~/.gdaas/init.zsh' $HOME/.zshrc || { print "MISSING .zshrc line"; exit 1 }
# A new interactive shell, as the user gets it: .zshrc sources init.zsh.
# It must be silent on stderr (warnings, "can't change option: zle", ...).
err=$(mktemp)
zsh -ic 'for t in nvim fzf eza bat rg zoxide lazygit gum; do (( $+commands[$t] )) || { print "MISSING $t"; exit 1 }; done; alias l >/dev/null || { print "MISSING alias l"; exit 1 }; print SHELL-OK' </dev/null 2>$err >$err.out || true
cat $err.out
if [[ -s $err ]]; then print "STDERR from the interactive shell:"; cat $err; exit 1; fi
grep -qx SHELL-OK $err.out && print E2E-OK
