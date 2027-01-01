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
