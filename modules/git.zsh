# Git aliases (after the omz module, so these win over OMZ's git plugin).
alias ga='git add'
alias gac='git add .; git commit -m'
alias gp='git push origin HEAD'
(( $+commands[lazygit] )) && alias lg='lazygit'
return 0
