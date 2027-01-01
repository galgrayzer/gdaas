# zinit bootstrap shared by the shell modules and the installer.
typeset -ga GDAAS_ZINIT_PLUGINS=(
  romkatv/powerlevel10k
  zsh-users/zsh-completions
  Aloxaf/fzf-tab
  zsh-users/zsh-autosuggestions
  zsh-users/zsh-syntax-highlighting
)

# gdaas::zinit_ensure — clone zinit if it is missing (not when offline).
gdaas::zinit_ensure() {
  [[ -r $ZINIT_HOME/zinit.zsh ]] && return 0
  [[ ${GDAAS_OFFLINE:-0} == 1 ]] && return 1
  mkdir -p -- ${ZINIT_HOME:h}
  git clone --quiet --depth 1 https://github.com/zdharma-continuum/zinit.git $ZINIT_HOME
}
