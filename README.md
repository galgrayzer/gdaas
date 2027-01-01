# GDaaS — galg-dev as a service

My terminal setup as a repo: zsh with Powerlevel10k, zinit plugins, Oh My Zsh
plugins, LazyVim, fzf, zoxide, eza, bat, ripgrep, lazygit, gum, tmux, a Nerd
Font and shared git settings. Works on macOS and Linux (Debian/Ubuntu, Arch,
Fedora), without sudo, and on air-gapped machines.

## Install

```sh
curl -fsSL https://raw.githubusercontent.com/galgrayzer/gdaas/main/install.sh | zsh
exec zsh   # the first interactive shell installs everything once
```

This clones to `~/.gdaas` and puts `source ~/.gdaas/init.zsh` at the top of
`~/.zshrc`. Your old `.zshrc` is kept below it (and backed up to
`.zshrc.gdaas-bak`).

## The gdaas command

| command | what it does |
|---|---|
| `gdaas install [--from <bundle>]` | install or repair everything; safe to re-run. `<bundle>` is a `.tar.gz` or an unpacked directory |
| `gdaas update [--self\|--plugins\|--tools]` | pull the repo, update plugins, re-install |
| `gdaas doctor` | check tools, links, font, startup time |
| `gdaas link` / `gdaas unlink [name...]` | manage config links (`nvim p10k tmux gitconfig`) |
| `gdaas config [edit\|path]` | pick modules, OMZ plugins, tools and configs; `edit` opens the file, `path` prints it |
| `gdaas bundle [--target linux-x86_64\|linux-arm64]` | build an air-gapped bundle |

## Customizing

- `~/.config/gdaas/config.zsh`: settings, read before anything loads.
  `gdaas config` edits a marked block in it; the rest is yours.
  - `GDAAS_MODULES` — modules in load order. Default:
    `history keybindings plugins omz completion widgets prompt tools aliases git`.
    `omz`, `completion`, `widgets` and `prompt` need `plugins`; `widgets` must come after `completion`.
  - `GDAAS_OMZ_PLUGINS` — Oh My Zsh plugins (`archlinux` loads only on Arch).
  - `GDAAS_SKIP_TOOLS` — tools not to install (`nvim fzf eza bat rg zoxide lazygit gum font`).
  - `GDAAS_LINKS` — configs to manage.
  - `GDAAS_AUTO_INSTALL=0` — never install from a new shell.
  - `GDAAS_PROMPT=none` — no Powerlevel10k.
- `~/.config/gdaas/local.zsh`: sourced last. Machine-only PATH entries and aliases.
- `~/.config/gdaas/modules/<name>.zsh`: your own modules; add `<name>` to `GDAAS_MODULES`.

Existing files are never overwritten: they move to `<file>.gdaas-bak`, and
`gdaas unlink` puts them back. Your name and email stay in `~/.gitconfig`; the
repo's git settings are *included* from it.

## Air-gapped machines

On a machine with internet and nvim:

```sh
gdaas bundle --target linux-x86_64
```

Copy `gdaas-bundle-linux-x86_64.tar.gz` over, then:

```sh
tar xzf gdaas-bundle-linux-x86_64.tar.gz && ./gdaas-bundle-linux-x86_64/install
```

The machine needs `zsh`, `git` and `tar`. If the bundle was built on a
different platform, treesitter parsers and Mason tools are left out.

## Developing

- Unit tests: `zsh tests/unit.zsh [pattern]`
- End to end (Docker): `tests/e2e.sh ubuntu|debian|arch|fedora|nosudo|airgap`
- Pin tool versions: `zsh scripts/pin-versions.zsh [tool=version ...]`, then commit `lib/versions.zsh`.
- Neovim plugin versions come from `config/nvim/lazy-lock.json`; `:Lazy update` in nvim rewrites it, then commit.
