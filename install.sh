#!/usr/bin/env zsh
# GDaaS bootstrap:
#   curl -fsSL https://raw.githubusercontent.com/galgrayzer/gdaas/main/install.sh | zsh
emulate -R zsh
setopt err_exit
: ${GDAAS_REPO:=https://github.com/galgrayzer/gdaas.git}
: ${GDAAS_DIR:=$HOME/.gdaas}
(( $+commands[git] )) || { print -u2 "gdaas: git is required"; exit 1 }
if [[ -e $GDAAS_DIR ]]; then
  print "gdaas: $GDAAS_DIR exists, updating it"
  git -C $GDAAS_DIR pull --ff-only --quiet || print -u2 "gdaas: could not update $GDAAS_DIR, keeping it as is"
else
  git clone --quiet --depth 1 $GDAAS_REPO $GDAAS_DIR
fi
source $GDAAS_DIR/lib/zshrc.zsh
gdaas::ensure_zshrc $GDAAS_DIR
print "gdaas: ready. Open a new terminal (or run: exec zsh) and the first-time install starts."
