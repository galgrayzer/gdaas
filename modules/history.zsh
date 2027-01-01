# Shared, de-duplicated history.
HISTSIZE=5000
: ${HISTFILE:=${ZDOTDIR:-$HOME}/.zsh_history}
SAVEHIST=$HISTSIZE
setopt appendhistory sharehistory hist_ignore_space hist_ignore_all_dups
setopt hist_save_no_dups hist_ignore_dups hist_find_no_dups

return 0
