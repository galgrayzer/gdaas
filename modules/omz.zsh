# Oh My Zsh library + plugins from GDAAS_OMZ_PLUGINS, as zinit snippets.
# Plugins listed in GDAAS_OMZ_ONLY_ON load only on that distro.
(( $+functions[zinit] )) || return 1
typeset -gA GDAAS_OMZ_ONLY_ON=(archlinux arch debian debian ubuntu debian dnf fedora macos macos brew macos)
zinit snippet OMZL::git.zsh
for _gdaas_p in $GDAAS_OMZ_PLUGINS; do
  [[ -z ${GDAAS_OMZ_ONLY_ON[$_gdaas_p]:-} || ${GDAAS_OMZ_ONLY_ON[$_gdaas_p]} == $GDAAS_DISTRO ]] || continue
  zinit snippet OMZP::$_gdaas_p
done
unset _gdaas_p

return 0
