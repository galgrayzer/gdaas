# GDaaS defaults. Override any of these in ~/.config/gdaas/config.zsh
# (or run `gdaas config`). Module order matters: see README.
typeset -ga GDAAS_MODULES=(history dirs keybindings plugins omz completion widgets prompt tools aliases git)
typeset -ga GDAAS_OMZ_PLUGINS=(git sudo kubectl kubectx command-not-found archlinux)
typeset -ga GDAAS_SKIP_TOOLS=()
typeset -ga GDAAS_LINKS=(nvim p10k tmux gitconfig claude)
typeset -g  GDAAS_AUTO_INSTALL=1
typeset -g  GDAAS_PROMPT=p10k
