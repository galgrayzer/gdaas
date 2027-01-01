# The installer: base packages (Linux) or Homebrew (macOS), tools, font,
# config links, zinit plugins, neovim plugins.

typeset -gA GDAAS_BASE_PKGS=(
  apt    "git curl unzip tar xz-utils gcc make fontconfig"
  pacman "git curl unzip tar xz gcc make fontconfig"
  dnf    "git curl unzip tar xz gcc make fontconfig"
)
typeset -ga GDAAS_BASE_CMDS=(git curl unzip tar xz gcc make)

install::base() {
  local -a missing=() pkgs
  local c pm
  for c in $GDAAS_BASE_CMDS; do (( $+commands[$c] )) || missing+=$c; done
  if (( ! $#missing )); then ui::step ok "base packages" '' "already present"; return 0; fi
  pm=$(gdaas::pkg_manager)
  if [[ -z ${GDAAS_BASE_PKGS[$pm]:-} ]]; then
    ui::step warn "base packages" '' "unknown package manager; install: $missing"; return 1
  fi
  if ! gdaas::has_sudo; then
    ui::step warn "base packages" '' "no sudo; ask an admin for: $missing"; return 1
  fi
  (( EUID == 0 )) || sudo -v || { ui::step warn "base packages" '' "sudo refused"; return 1 }
  pkgs=(${=GDAAS_BASE_PKGS[$pm]})
  local st=0
  case $pm in
    apt) ui::spin "base packages (apt)" gdaas::sudo env DEBIAN_FRONTEND=noninteractive \
           sh -c 'apt-get update -q && apt-get install -yq "$@"' sh $pkgs || st=$? ;;
    pacman) ui::spin "base packages (pacman)" gdaas::sudo pacman -S --needed --noconfirm $pkgs || st=$? ;;
    dnf) ui::spin "base packages (dnf)" gdaas::sudo dnf install -y $pkgs || st=$? ;;
  esac
  if (( st )); then ui::step fail "base packages" '' "see $GDAAS_LOG"; return 1; fi
  ui::step ok "base packages" '' "$pkgs"
}

install::brew() {
  (( $+commands[brew] )) && return 0
  local p
  for p in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    if [[ -x $p ]]; then eval "$($p shellenv)"; return 0; fi
  done
  ui::info "installing Homebrew (it asks for your password)"
  sudo -v || return 1
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" || return 1
  for p in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    if [[ -x $p ]]; then eval "$($p shellenv)"; return 0; fi
  done
  return 1
}

install::tool() { # <tool>
  local tool=$1 v=${GDAAS_VERSION[$1]:-}
  if tools::is_current $tool; then
    ui::step ok $tool "$( [[ $(gdaas::os) == darwin ]] && print brew || print $v )" "up to date"; return 0
  fi
  if [[ $(gdaas::os) == darwin ]]; then
    if ui::spin "$tool (brew install)" brew install ${GDAAS_TOOL[${tool}:brew]}; then
      ui::step ok $tool brew "installed"
    else
      ui::step fail $tool brew "see $GDAAS_LOG"; return 1
    fi
  elif fetch::install_tool $tool $(gdaas::target); then
    ui::step ok $tool $v "${GDAAS_BIN/#$HOME/~}"
  else
    ui::step fail $tool $v; return 1
  fi
}

install::font() {
  if ! gdaas::has_desktop; then ui::step skip "Nerd Font" '' "skipped (no desktop)"; return 0; fi
  if tools::is_current font; then ui::step ok "Nerd Font" '' "up to date"; return 0; fi
  if [[ $(gdaas::os) == darwin ]]; then
    ui::spin "Nerd Font (brew)" brew install --cask ${GDAAS_TOOL[font:cask]} \
      && { ui::step ok "Nerd Font" brew "JetBrainsMono"; return 0 }
    ui::step fail "Nerd Font" '' "see $GDAAS_LOG"; return 1
  fi
  local file
  file=$(fetch::asset font $(gdaas::target)) || { ui::step fail "Nerd Font"; return 1 }
  rm -rf -- $GDAAS_FONT_DIR
  fetch::unpack $file $GDAAS_FONT_DIR || { ui::step fail "Nerd Font"; return 1 }
  (( $+commands[fc-cache] )) && fc-cache -f $GDAAS_FONT_DIR >/dev/null 2>&1
  tools::mark_installed font
  ui::step ok "Nerd Font" ${GDAAS_VERSION[font]} "JetBrainsMono"
}

install::plugins() {
  if ui::spin "zsh plugins" zsh -fc "GDAAS_ROOT=${(q)GDAAS_ROOT}; source \$GDAAS_ROOT/lib/core.zsh; source \$GDAAS_ROOT/defaults.zsh; [[ -r \$GDAAS_CONFIG_DIR/config.zsh ]] && source \$GDAAS_CONFIG_DIR/config.zsh; source \$GDAAS_ROOT/lib/zinit.zsh; gdaas::zinit_fetch_all"; then
    ui::step ok "zsh plugins" '' "zinit + $#GDAAS_ZINIT_PLUGINS plugins + $#GDAAS_OMZ_PLUGINS OMZ"
  else
    ui::step fail "zsh plugins" '' "see $GDAAS_LOG"; return 1
  fi
}

# install::lazy_restore <lockfile> — check out every neovim plugin at its
# lazy-lock.json commit. On a first start LazyVim installs lazy.nvim and
# LazyVim before it knows the rest of the spec, rewrites the lockfile with
# only those, then installs the rest at their latest commits; so when the
# lockfile changed, put it back and restore again (now with the whole spec).
install::lazy_restore() {
  local lock=$1 saved
  saved=$(mktemp) || return 1
  {
    cp -- $lock $saved || return 1
    nvim --headless "+Lazy! restore" +qa || return 1
    [[ "$(<$lock)" == "$(<$saved)" ]] && return 0
    cp -- $saved $lock && nvim --headless "+Lazy! restore" +qa || return 1
    [[ "$(<$lock)" == "$(<$saved)" ]] && return 0
    cp -- $saved $lock
    ui::warn "neovim plugins are not all at their lazy-lock.json commits (lazy-lock.json kept as is)"
    return 1
  } always {
    rm -f -- $saved
  }
}

install::nvim_plugins() {
  (( $+commands[nvim] )) || { ui::step skip "neovim plugins" '' "nvim not installed"; return 0 }
  [[ ${GDAAS_LINKS[(Ie)nvim]} -gt 0 ]] || { ui::step skip "neovim plugins" '' "nvim config not managed"; return 0 }
  if ui::spin "neovim plugins" install::lazy_restore $GDAAS_ROOT/config/nvim/lazy-lock.json; then
    ui::step ok "neovim plugins" '' "from lazy-lock.json"
  else
    ui::step fail "neovim plugins" '' "see $GDAAS_LOG"; return 1
  fi
}

install::run() {
  local t
  integer fails=0
  local -a tools=(${GDAAS_TOOLS:|GDAAS_SKIP_TOOLS})
  mkdir -p -- $GDAAS_STATE
  : >| $GDAAS_LOG
  # Tools land in GDAAS_BIN, which a fresh machine's PATH lacks until the new
  # shell; later steps (neovim plugins) need them now.
  (( ${path[(Ie)$GDAAS_BIN]} )) || path=($GDAAS_BIN $path)
  ui::box "GDaaS · install" "$(gdaas::target) · $(gdaas::pkg_manager) · $#tools tools · $#GDAAS_LINKS links"
  if [[ $(gdaas::os) == darwin ]]; then
    install::brew || { ui::step fail brew '' "Homebrew is required on macOS"; return 1 }
  else
    install::base   # a warning here is not fatal: the tools don't need it
  fi
  for t in $tools; do install::tool $t || (( fails++ )); done
  rehash
  (( ${GDAAS_SKIP_TOOLS[(Ie)font]} )) || install::font || (( fails++ ))
  links::apply_all || (( fails++ ))
  install::plugins || (( fails++ ))
  install::nvim_plugins || (( fails++ ))
  print
  if (( fails == 0 )); then
    : >| $GDAAS_STATE/installed
    ui::ok "done — open a new shell (exec zsh) to use everything"
    return 0
  fi
  ui::warn "$fails step(s) failed. Run 'gdaas install' again to retry only those. Log: ${GDAAS_LOG/#$HOME/~}"
  return 1
}
