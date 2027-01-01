# Air-gapped bundles: everything `gdaas install` would download, in one tarball.
gdaas::require zshrc install
typeset -ga GDAAS_BUNDLE_TARGETS=(linux-x86_64 linux-arm64)

# p10k downloads gitstatusd at the first prompt; a bundle ships it in the
# plugin's gitstatus/usrbin, where p10k looks first. Which file and version:
# the plugin's install.info (what p10k itself would download). Its sha256 is
# pinned in lib/versions.zsh by scripts/pin-versions.zsh.
typeset -gA GDAAS_GITSTATUSD_ARCH=(linux-x86_64 x86_64 linux-arm64 aarch64)

bundle::gitstatusd_info() { # <gitstatus dir> <uname -m> → "file version sha256"
  local uname_s=linux uname_m=$2 line uname_s_glob uname_m_glob file version sha256
  [[ -r $1/install.info ]] || return 1
  while IFS= read -r line; do
    [[ -z ${line//[[:space:]]/} || $line == \#* ]] && continue
    uname_s_glob= uname_m_glob= file= version= sha256=
    eval "$line" || return 1
    [[ $uname_s == ${~uname_s_glob} && $uname_m == ${~uname_m_glob} ]] || continue
    [[ -n $file && -n $version && -n $sha256 ]] || return 1
    print -r -- "$file $version $sha256"
    return 0
  done < $1/install.info
  return 1
}

bundle::gitstatusd_key() { print -r -- "$1-$2.tar.gz" } # <file> <version> → versions.zsh key

bundle::gitstatusd() { # <gitstatus dir> <target> <work dir>
  local dir=$1 m=${GDAAS_GITSTATUSD_ARCH[$2]:-} key want
  local -a info
  info=(${=$(bundle::gitstatusd_info $dir $m)})
  (( $#info == 3 )) || { ui::error "gitstatusd: no entry for linux-$m in $dir/install.info"; return 1 }
  key=$(bundle::gitstatusd_key $info[1] $info[2])
  want=${GDAAS_SHA256[$key]:-}
  if [[ -z $want ]]; then
    ui::error "gitstatusd $info[2] is not pinned in lib/versions.zsh; run scripts/pin-versions.zsh"; return 1
  fi
  [[ $want == $info[3] ]] || { ui::error "gitstatusd: lib/versions.zsh and powerlevel10k disagree on $key"; return 1 }
  curl -fsSL --retry 2 -o $3/$key -- https://github.com/romkatv/gitstatus/releases/download/$info[2]/$info[1].tar.gz || return 1
  [[ $(fetch::sha256 $3/$key) == $want ]] || { ui::error "gitstatusd: checksum mismatch for $key"; return 1 }
  mkdir -p -- $dir/usrbin && tar -xzf $3/$key -C $dir/usrbin && [[ -x $dir/usrbin/$info[1] ]]
}

bundle::strip_native() { # <nvim-data dir> — drop files built for the host arch
  rm -rf -- $1/mason $1/site/parser $1/lazy/nvim-treesitter/parser
  find $1 \( -name '*.so' -o -name '*.dylib' \) -type f -delete 2>/dev/null
  return 0
}

bundle::nvim_restore() { # <work dir> — neovim plugins into <work>/ndata
  local -x XDG_CONFIG_HOME=$1/cfg XDG_DATA_HOME=$1/ndata XDG_STATE_HOME=$1/nstate XDG_CACHE_HOME=$1/ncache
  install::lazy_restore $XDG_CONFIG_HOME/nvim/lazy-lock.json
}

bundle::build() { # <target> <out>
  local target=$1 out=${2:a} work b name=gdaas-bundle-$1 t origin
  (( ${GDAAS_BUNDLE_TARGETS[(Ie)$target]} )) || { ui::error "unsupported target $target (use: $GDAAS_BUNDLE_TARGETS)"; return 1 }
  gdaas::online || { ui::error "building a bundle needs the internet"; return 1 }
  (( $+commands[nvim] )) || { ui::error "building a bundle needs nvim on this machine"; return 1 }
  work=$(mktemp -d); b=$work/$name
  mkdir -p -- $b
  {
    ui::box "GDaaS · bundle" "$target → ${out/#$HOME/~}"
    [[ -z $(git -C $GDAAS_ROOT status --porcelain) ]] || ui::step warn repo '' "uncommitted changes are NOT included"
    git clone --quiet $GDAAS_ROOT $b/gdaas || return 1
    origin=$(git -C $GDAAS_ROOT remote get-url origin 2>/dev/null) && git -C $b/gdaas remote set-url origin $origin
    ui::step ok repo '' "$(git -C $b/gdaas log -1 --format='%h %s')"

    for t in $GDAAS_TOOLS font; do
      GDAAS_CACHE=$b fetch::asset $t $target >/dev/null || return 1
      ui::step ok $t ${GDAAS_VERSION[$t]} "$(tools::asset $t $target)"
    done

    ui::spin "zsh plugins" env XDG_DATA_HOME=$work/data zsh -fc "GDAAS_ROOT=${(q)GDAAS_ROOT}; source \$GDAAS_ROOT/lib/core.zsh; source \$GDAAS_ROOT/defaults.zsh; source \$GDAAS_ROOT/lib/zinit.zsh; gdaas::zinit_fetch_all" \
      || { ui::step fail "zsh plugins" '' "see $GDAAS_LOG"; return 1 }
    mv -- $work/data/zinit $b/zinit
    ui::step ok "zsh plugins" '' "zinit + plugins + OMZ snippets"
    bundle::gitstatusd $b/zinit/plugins/romkatv---powerlevel10k/gitstatus $target $work \
      || { ui::step fail gitstatusd; return 1 }
    ui::step ok gitstatusd '' "for powerlevel10k's git status"

    mkdir -p -- $work/cfg
    cp -R -- $b/gdaas/config/nvim $work/cfg/nvim   # HEAD, as shipped
    ui::spin "neovim plugins" bundle::nvim_restore $work \
      || { ui::step fail "neovim plugins" '' "see $GDAAS_LOG"; return 1 }
    mv -- $work/ndata/nvim $b/nvim-data
    if [[ $(gdaas::target) != $target ]]; then
      bundle::strip_native $b/nvim-data
      ui::step warn "neovim plugins" '' "built on $(gdaas::target): treesitter parsers and Mason tools left out"
    else
      ui::step ok "neovim plugins" '' "from lazy-lock.json"
    fi

    print -r -- $target > $b/TARGET
    print -rl -- '#!/usr/bin/env zsh' '# Install GDaaS from this bundle, offline.' \
      'exec zsh "${0:a:h}/gdaas/bin/gdaas" install --from "${0:a:h}"' > $b/install
    chmod 755 $b/install
    ui::spin "packing" tar -czf $out -C $work $name || { ui::step fail packing; return 1 }
    ui::step ok bundle "$(du -h $out | cut -f1)" "${out/#$HOME/~}"
    print
    ui::info "on the air-gapped machine: tar xzf ${out:t} && ./$name/install"
  } always {
    rm -rf -- $work
  }
}

# A tarball is unpacked into GDAAS_BUNDLE_TMP, which the caller removes after
# the install (GDAAS_CACHE points into it).
bundle::repoint_links() { # <zinit dir> — absolute links zinit made on the builder
  # completions/_ab -> <builder>/zinit/plugins/.../_ab, and the chain
  # completions/_zinit -> <builder>/zinit/plugins/_local---zinit/_zinit -> <builder>/zinit/zinit.git/_zinit
  emulate -L zsh -o extended_glob
  local l t
  for l in $1/**/*(ND@); do
    t=$(readlink -- $l)
    [[ $t == /* && ! -e $t && ! -L $t ]] || continue
    [[ $t == (#b)*/zinit/((plugins|zinit.git|snippets|completions)/*) ]] || continue
    ln -sfn -- $1/$match[1] $l
  done
  return 0
}

bundle::use() { # <tarball or directory>
  local src=$1 dir tmp data=${XDG_DATA_HOME:-$HOME/.local/share}
  local -a found
  if [[ -f $src ]]; then
    tmp=$(mktemp -d); typeset -g GDAAS_BUNDLE_TMP=$tmp
    tar -xzf $src -C $tmp || { ui::error "could not unpack $src"; return 1 }
    found=($tmp/gdaas-bundle-*(N/)); dir=${found[1]:-}
  else
    dir=${src:a}
  fi
  [[ -n $dir && -r $dir/TARGET ]] || { ui::error "$src is not a GDaaS bundle"; return 1 }
  if [[ $(<$dir/TARGET) != $(gdaas::target) ]]; then
    ui::error "bundle is for $(<$dir/TARGET), this machine is $(gdaas::target)"; return 1
  fi
  if [[ ! -e $HOME/.gdaas ]]; then
    cp -R -- $dir/gdaas $HOME/.gdaas || return 1
  fi
  typeset -g GDAAS_ROOT=$HOME/.gdaas
  mkdir -p -- $data/zinit $data/nvim
  cp -R -- $dir/zinit/. $data/zinit/ || return 1
  bundle::repoint_links $data/zinit
  cp -R -- $dir/nvim-data/. $data/nvim/ || return 1
  typeset -g GDAAS_CACHE=$dir
  export GDAAS_OFFLINE=1
  mkdir -p -- $GDAAS_STATE
  : >| $GDAAS_STATE/offline
  gdaas::ensure_zshrc || return 1
  ui::ok "using bundle $(<$dir/TARGET) (offline mode)"
}
