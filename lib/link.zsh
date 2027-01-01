# Symlink management with backups. A file or directory in the way is moved to
# <dest>.gdaas-bak and put back by link::remove.

link::status() { # <src> <dest> → linked | missing | conflict
  local src=$1 dest=$2
  if [[ -L $dest && ${dest:A} == ${src:A} ]]; then
    print linked
  elif [[ -e $dest || -L $dest ]]; then
    print conflict
  else
    print missing
  fi
}

link::apply() { # <src> <dest>
  local src=$1 dest=$2
  case $(link::status $src $dest) in
    linked) return 0 ;;
    conflict)
      if [[ -e $dest.gdaas-bak || -L $dest.gdaas-bak ]]; then
        ui::error "$dest is in the way and $dest.gdaas-bak already exists; move one of them"
        return 1
      fi
      mv -- $dest $dest.gdaas-bak || return 1
      ;;
  esac
  mkdir -p -- ${dest:h} && ln -s -- $src $dest
}

link::remove() { # <src> <dest>
  local src=$1 dest=$2
  [[ $(link::status $src $dest) == linked ]] || return 0
  rm -- $dest || return 1
  if [[ -e $dest.gdaas-bak || -L $dest.gdaas-bak ]]; then
    mv -- $dest.gdaas-bak $dest
  fi
}

link::git_status() { # <file>
  if git config --global --get-all include.path 2>/dev/null | grep -qxF -- "$1"; then
    print linked
  else
    print missing
  fi
}

link::git_include() { # <file>
  [[ $(link::git_status $1) == linked ]] && return 0
  git config --global --add include.path "$1"
}

link::git_uninclude() { # <file>
  emulate -L zsh -o extended_glob
  [[ $(link::git_status $1) == linked ]] || return 0
  # A regex matching exactly <file>, not --fixed-value (git 2.30+ only).
  local special='[][.*+?^$|(){}\\]'
  git config --global --unset include.path "^${1//(#m)$~special/\\$MATCH}\$"
}

# Claude Code reads its status line from "statusLine" in settings.json, so
# linking the script is not enough. These edit that one key with jq and leave
# every other key alone. A statusLine of the user's own is never replaced.

link::_json_write() { # <file> <jq args...> — rewrite <file> (or create it) atomically
  local file=$1 tmp; shift
  mkdir -p -- ${file:h} || return 1
  tmp=$(mktemp -- "$file.XXXXXX") || return 1
  # cp -p first so the new file keeps the old one's permissions.
  if [[ -e $file ]]; then cp -p -- $file $tmp && jq "$@" -- $file >| $tmp
  else jq -n "$@" >| $tmp; fi || { rm -f -- $tmp; return 1 }
  mv -f -- $tmp $file
}

link::claude_statusline_status() { # <command> <settings.json> → ours | absent | other | invalid
  local cmd=$1 file=$2
  [[ -e $file ]] || { print absent; return 0 }
  jq -e 'type == "object"' -- $file >/dev/null 2>&1 || { print invalid; return 0 }
  jq -e --arg c $cmd '.statusLine.command == $c' -- $file >/dev/null && { print ours; return 0 }
  jq -e 'has("statusLine")' -- $file >/dev/null && print other || print absent
}

link::claude_statusline_apply() { # <command> <settings.json>
  local cmd=$1 file=${2:A}   # :A writes through a settings.json that is itself a link
  if (( ! $+commands[jq] )); then
    ui::warn "jq not found; add this to ${2/#$HOME/~} yourself:" \
      "\"statusLine\": {\"type\": \"command\", \"command\": \"$cmd\"}"
    return 0
  fi
  case $(link::claude_statusline_status $cmd $file) in
    ours) return 0 ;;
    invalid) ui::error "${2/#$HOME/~} is not a JSON object; not touching it"; return 1 ;;
    other)
      ui::info "${2/#$HOME/~} already has a statusLine of yours; left it." \
        "To use gdaas's, set its command to $cmd"
      return 0 ;;
  esac
  link::_json_write $file --arg c $cmd '.statusLine = {type: "command", command: $c}'
}

link::claude_statusline_remove() { # <command> <settings.json>
  local cmd=$1 file=${2:A}
  (( $+commands[jq] )) || return 0
  [[ $(link::claude_statusline_status $cmd $file) == ours ]] || return 0
  link::_json_write $file 'del(.statusLine)'
}
