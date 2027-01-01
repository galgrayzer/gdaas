# Emacs keys (load before plugins so their bindings land in the emacs keymap).
bindkey -e
bindkey '^p' history-search-backward
bindkey '^n' history-search-forward
bindkey '^[w' kill-region

return 0
