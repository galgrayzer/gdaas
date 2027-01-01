cmd::help() {
  ui::box "GDaaS" "galg-dev as a service · ${GDAAS_ROOT/#$HOME/~}"
  print -r -- "
 ${UI[bold]}usage:${UI[reset]} gdaas <command> [options]

   install [--from <bundle>]          install or repair everything
   update [--self|--plugins|--tools]  pull the repo, update plugins, bump tools
   doctor                             check tools, links, font and startup time
   link [name...] / unlink [name...]  apply or remove config links (${(k)GDAAS_LINK_SRC:-nvim p10k tmux gitconfig claude})
   bundle [--target <t>] [--out <f>]  build an air-gapped bundle
   config [edit|path]                 choose modules, plugins, tools and links
   help                               this screen"
}
