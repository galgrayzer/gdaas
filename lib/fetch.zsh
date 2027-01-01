# Download, verify and unpack release assets. Verified downloads are cached in
# $GDAAS_CACHE/dl — the same folder an air-gapped bundle ships.

fetch::sha256() {
  if (( $+commands[sha256sum] )); then sha256sum -- "$1" | cut -d' ' -f1
  else shasum -a 256 -- "$1" | cut -d' ' -f1; fi
}

fetch::download() { # <url> <dest> <label> — progress bar on stderr when in color
  local url=$1 dest=$2 label=$3 tmp=$2.part
  mkdir -p -- ${dest:h}
  if (( ! UI_COLOR )); then
    curl -fsSL --retry 2 -o $tmp -- $url && mv -- $tmp $dest
    return
  fi
  setopt local_options no_monitor no_notify
  zmodload zsh/zselect
  integer total size pct
  total=$(curl -fsSLI -- $url 2>/dev/null | tr -d '\r' | awk 'tolower($1)=="content-length:" {n=$2} END {print n+0}')
  curl -fsSL --retry 2 -o $tmp -- $url &
  local pid=$!
  while kill -0 $pid 2>/dev/null; do
    size=0; [[ -f $tmp ]] && size=$(wc -c < $tmp)
    if (( total > 0 )); then
      pct=$(( size * 100 / total ))
      printf '\r %s⠿%s %-14s downloading %s %3d%%' "${UI[cyan]}" "${UI[reset]}" "$label" "$(ui::bar $pct)" $pct >&2
    else
      printf '\r %s⠿%s %-14s downloading %d KB' "${UI[cyan]}" "${UI[reset]}" "$label" $(( size / 1024 )) >&2
    fi
    zselect -t 10
  done
  printf '\r\e[2K' >&2
  wait $pid && mv -- $tmp $dest
}

fetch::asset() { # <tool> <target> → prints the verified cached file
  local tool=$1 target=$2 asset file sum url
  asset=$(tools::asset $tool $target) || { ui::error "$tool: no build for $target"; return 1 }
  sum=${GDAAS_SHA256[$asset]:-}
  [[ -n $sum ]] || { ui::error "$tool: no checksum pinned for $asset (run scripts/pin-versions.zsh)"; return 1 }
  file=$GDAAS_CACHE/dl/$asset
  [[ -f $file && $(fetch::sha256 $file) == $sum ]] && { print -r -- $file; return 0 }
  if [[ ${GDAAS_OFFLINE:-0} == 1 ]]; then
    ui::error "$tool: $asset is not in the bundle and this machine is offline"
    return 1
  fi
  url=$(tools::url $tool $target)
  fetch::download $url $file $tool || { rm -f -- $file.part; ui::error "$tool: download failed ($url)"; return 1 }
  if [[ $(fetch::sha256 $file) != $sum ]]; then
    rm -f -- $file
    ui::error "$tool: checksum mismatch for $asset"
    return 1
  fi
  print -r -- $file
}

fetch::unpack() { # <archive> <dir>
  mkdir -p -- $2
  case $1 in
    *.tar.gz|*.tgz) tar -xzf $1 -C $2 ;;
    *.tar.xz) tar -xJf $1 -C $2 ;;
    *.zip) unzip -qo $1 -d $2 ;;
    *) ui::error "don't know how to unpack $1"; return 1 ;;
  esac
}

fetch::install_tool() { # <tool> <target> — install a pinned Linux tool into ~/.local/bin
  local tool=$1 target=$2 file tmp bin=${GDAAS_TOOL[${1}:bin]}
  local -a found
  file=$(fetch::asset $tool $target) || return 1
  mkdir -p -- $GDAAS_BIN
  if [[ ${GDAAS_TOOL[${tool}:kind]} == raw ]]; then
    cp -- $file $GDAAS_BIN/$bin && chmod 755 $GDAAS_BIN/$bin || return 1
    tools::mark_installed $tool
    return 0
  fi
  tmp=$(mktemp -d)
  {
    fetch::unpack $file $tmp || return 1
    case ${GDAAS_TOOL[${tool}:kind]} in
      tree)
        found=($tmp/*(N/))
        (( $#found == 1 )) || { ui::error "$tool: unexpected archive layout"; return 1 }
        mkdir -p -- $GDAAS_TOOLS_DIR
        rm -rf -- $GDAAS_TOOLS_DIR/$tool
        mv -- $found[1] $GDAAS_TOOLS_DIR/$tool
        ln -sf -- $GDAAS_TOOLS_DIR/$tool/bin/$bin $GDAAS_BIN/$bin
        ;;
      *)
        found=($tmp/**/$bin(N.))
        (( $#found )) || { ui::error "$tool: $bin not found in $file:t"; return 1 }
        cp -- $found[1] $GDAAS_BIN/$bin && chmod 755 $GDAAS_BIN/$bin
        ;;
    esac
    tools::mark_installed $tool
  } always {
    rm -rf -- $tmp
  }
}
