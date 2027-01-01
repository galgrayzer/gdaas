# GDaaS entry point. Put `source ~/.gdaas/init.zsh` at the top of ~/.zshrc.
# Order: settings → PATH → first-time install → instant prompt → modules → local.zsh.

typeset -g GDAAS_ROOT=${GDAAS_ROOT:-${${(%):-%x}:a:h}}
source $GDAAS_ROOT/lib/core.zsh
source $GDAAS_ROOT/lib/os.zsh
source $GDAAS_ROOT/defaults.zsh
typeset -ga _gdaas_warnings=()
# User files and modules are sourced inside `{ } always { TRY_BLOCK_ERROR=0 }`:
# a fatal error in one (`${x?}`, a bad substitution) would otherwise abort the
# rest of init.zsh and of .zshrc in an interactive shell, with no warning.
# (config.zsh and local.zsh may end on a false condition; only modules report
# failure through their status.)
if [[ -r $GDAAS_CONFIG_DIR/config.zsh ]]; then
  _gdaas_e=1
  { source $GDAAS_CONFIG_DIR/config.zsh; _gdaas_e=0 } always { TRY_BLOCK_ERROR=0 }
  (( _gdaas_e )) && _gdaas_warnings+=("${GDAAS_CONFIG_DIR/#$HOME/~}/config.zsh failed to load")
fi

# PATH: Homebrew's environment first, then our tools and CLI in front of it.
if [[ -z ${HOMEBREW_PREFIX:-} ]]; then
  for _gdaas_b in /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
    if [[ -x $_gdaas_b ]]; then eval "$($_gdaas_b shellenv)"; break; fi
  done
fi
typeset -gU path
path=($GDAAS_BIN $GDAAS_ROOT/bin "${path[@]}")

[[ -e $GDAAS_STATE/offline ]] && export GDAAS_OFFLINE=1
typeset -g GDAAS_DISTRO=${GDAAS_DISTRO:-$(gdaas::distro)}

source $GDAAS_ROOT/lib/autoinstall.zsh
gdaas::auto_install

# Powerlevel10k instant prompt: after anything that may print.
if [[ $GDAAS_PROMPT == p10k && -r ${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh ]]; then
  source ${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh
fi

source $GDAAS_ROOT/lib/zinit.zsh
typeset -ga GDAAS_MODULE_PATH=($GDAAS_CONFIG_DIR/modules $GDAAS_ROOT/modules)
# Modules signal failure with `return 1`. A module whose last line is a
# conditional (`[[ -f x ]] && foo`) must end with `return 0`, or it is reported
# as failed to load.
#
# Modules (and zinit and the plugins they load) run under zsh's default options,
# whatever the user set before (ksharrays, shwordsplit, ...): `emulate zsh`, not
# in a function, so what a module sets (history.zsh's setopt, aliases,
# functions) stays. Afterwards every option goes back to the user's value unless
# a module moved it away from zsh's default; a module cannot force an option
# back to its default over a value the user set before init.zsh.
typeset -gA _gdaas_user_opts=("${(@kv)options[@]}")
emulate zsh
typeset -gA _gdaas_zsh_opts=("${(@kv)options[@]}")
for _gdaas_m in "${GDAAS_MODULES[@]}"; do
  _gdaas_f=''
  for _gdaas_d in "${GDAAS_MODULE_PATH[@]}"; do
    if [[ -r $_gdaas_d/$_gdaas_m.zsh ]]; then _gdaas_f=$_gdaas_d/$_gdaas_m.zsh; break; fi
  done
  if [[ -z $_gdaas_f ]]; then
    _gdaas_warnings+=("unknown module '$_gdaas_m'")
  else
    _gdaas_e=1
    { source $_gdaas_f && _gdaas_e=0 } always { TRY_BLOCK_ERROR=0 }
    (( _gdaas_e )) && _gdaas_warnings+=("module '$_gdaas_m' failed to load")
  fi
done
for _gdaas_o in "${(@k)options[@]}"; do
  if [[ ${options[$_gdaas_o]} == "${_gdaas_zsh_opts[$_gdaas_o]:-}" &&
        ${options[$_gdaas_o]} != "${_gdaas_user_opts[$_gdaas_o]:-}" ]]; then
    options[$_gdaas_o]=${_gdaas_user_opts[$_gdaas_o]}
  fi
done

if [[ -r $GDAAS_CONFIG_DIR/local.zsh ]]; then
  _gdaas_e=1
  { source $GDAAS_CONFIG_DIR/local.zsh; _gdaas_e=0 } always { TRY_BLOCK_ERROR=0 }
  (( _gdaas_e )) && _gdaas_warnings+=("${GDAAS_CONFIG_DIR/#$HOME/~}/local.zsh failed to load")
fi

source $GDAAS_ROOT/lib/tools.zsh
gdaas::missing_tools
(( ${#reply[@]} )) && _gdaas_warnings+=("${#reply[@]} tools missing (${reply[*]})")

if (( ${#_gdaas_warnings[@]} )); then
  print -ru2 -- "gdaas: ${(j:; :)_gdaas_warnings[@]} — run 'gdaas doctor'"
fi
unset _gdaas_b _gdaas_e _gdaas_m _gdaas_f _gdaas_d _gdaas_o _gdaas_user_opts _gdaas_zsh_opts _gdaas_warnings
