gdaas::require config tools links

cmd::config() { # [edit|path]
  local file=$GDAAS_CONFIG_DIR/config.zsh
  case ${1:-} in
    path) print -r -- $file; return 0 ;;
    edit) [[ -e $file ]] || config::write_block $file "GDAAS_AUTO_INSTALL=$GDAAS_AUTO_INSTALL"
          ${=EDITOR:-nvim} $file; return ;;
    '') ;;
    *) ui::error "unknown option: $1 (use: gdaas config [edit|path])"; return 2 ;;
  esac
  [[ -t 0 ]] || { ui::error "gdaas config is interactive; use 'gdaas config edit'"; return 1 }

  local -a modules omz tools links skip
  local out
  local -a all_tools=($GDAAS_TOOLS font)
  out=$(ui::choose_many "Modules (load order is kept)" "${(j:,:)GDAAS_MODULES}" $(config::available_modules)) || { ui::info "cancelled, nothing changed"; return 1 }
  modules=(${(f)out})
  out=$(ui::choose_many "Oh My Zsh plugins" "${(j:,:)GDAAS_OMZ_PLUGINS}" $(config::omz_options)) || { ui::info "cancelled, nothing changed"; return 1 }
  omz=(${(f)out})
  out=$(ui::choose_many "Tools to install" "${(j:,:)${all_tools:|GDAAS_SKIP_TOOLS}}" $all_tools) || { ui::info "cancelled, nothing changed"; return 1 }
  tools=(${(f)out})
  skip=(${all_tools:|tools})
  out=$(ui::choose_many "Configs to manage" "${(j:,:)GDAAS_LINKS}" ${(ok)GDAAS_LINK_SRC}) || { ui::info "cancelled, nothing changed"; return 1 }
  links=(${(f)out})

  config::write_block $file \
    "GDAAS_MODULES=(${modules})" \
    "GDAAS_OMZ_PLUGINS=(${(u)omz})" \
    "GDAAS_SKIP_TOOLS=(${skip})" \
    "GDAAS_LINKS=(${links})" \
    "GDAAS_AUTO_INSTALL=$GDAAS_AUTO_INSTALL"
  ui::ok "saved ${file/#$HOME/~}"
  if ui::confirm "Apply now (gdaas install)?"; then
    zsh $GDAAS_ROOT/bin/gdaas install
  else
    ui::info "run 'gdaas install' and open a new shell to apply"
  fi
}
