# GDaaS — galg-dev as a service

My terminal setup as a repo: zsh with Powerlevel10k, zinit plugins, Oh My Zsh
plugins, LazyVim, fzf, zoxide, eza, bat, ripgrep, lazygit, gum, jq, tmux, a Nerd
Font, shared git settings and a Claude Code status line. Works on macOS and
Linux (Debian/Ubuntu, Arch, Fedora), without sudo, and on air-gapped machines.

## Install

```sh
curl -fsSL https://raw.githubusercontent.com/galgrayzer/gdaas/main/install.sh | zsh
exec zsh   # the first interactive shell installs everything once
```

This clones to `~/.gdaas` (or `$GDAAS_DIR`) and puts `source ~/.gdaas/init.zsh`
at the top of `~/.zshrc`. Your old `.zshrc` is kept below it (and backed up to
`.zshrc.gdaas-bak`); a symlinked `.zshrc` stays a link.

GDaaS is a zsh setup: zsh must be your login shell (`chsh -s $(command -v zsh)`).
The installer puts its tools in `~/.local/bin` and replaces a tool of the same
name already there (`nvim`, `fzf`, `eza`, `bat`, `rg`, `zoxide`, `lazygit`, `gum`, `jq`).

Set unusual shell options (`ksharrays`, `nounset`, ...) *after* the source line:
GDaaS loads its modules under zsh's default options, but upstream plugins break
under some options once your shell is running.

## The gdaas command

`gdaas <Tab>` completes subcommands, their options and link names.

| command | what it does |
|---|---|
| `gdaas install [--from <bundle>]` | install or repair everything; safe to re-run. `<bundle>` is a `.tar.gz` or an unpacked directory |
| `gdaas update [--self\|--plugins\|--tools]` | pull the repo, update plugins, re-install |
| `gdaas doctor` | check tools, links, font, startup time |
| `gdaas link [name...]` / `gdaas unlink [name...]` | manage config links (`nvim p10k tmux gitconfig claude`) |
| `gdaas config [edit\|path]` | pick modules, OMZ plugins, tools and configs; `edit` opens the file, `path` prints it |
| `gdaas bundle [--target linux-x86_64\|linux-arm64] [--out <file>]` | build an air-gapped bundle (default: `./gdaas-bundle-<target>.tar.gz`) |

## Customizing

- `~/.config/gdaas/config.zsh`: settings, read before anything loads.
  `gdaas config` edits a marked block in it; the rest is yours.
  - `GDAAS_MODULES` — modules in load order. Default:
    `history dirs keybindings plugins omz completion widgets prompt tools aliases git`.
    `omz`, `completion`, `widgets` and `prompt` need `plugins`; `widgets` must come after `completion`.
    `dirs` lets you change directory without `cd`: type `..`, `~` or any directory path alone;
    `-` goes back, `...`/`....` go up two/three levels, and `cd -<n>` picks from the directory stack.
  - `GDAAS_OMZ_PLUGINS` — Oh My Zsh plugins (`archlinux` loads only on Arch).
  - `GDAAS_SKIP_TOOLS` — tools not to install (`nvim fzf eza bat rg zoxide lazygit gum jq font`).
  - `GDAAS_LINKS` — configs to manage.
  - `GDAAS_AUTO_INSTALL=0` — never install from a new shell.
  - `GDAAS_PROMPT=none` — no Powerlevel10k.
- `~/.config/gdaas/local.zsh`: sourced last. Machine-only PATH entries and aliases.
- `~/.config/gdaas/modules/<name>.zsh`: your own modules; add `<name>` to `GDAAS_MODULES`.
- Neovim autosaves modified files (on leaving insert mode, ~1s after a normal-mode
  change, on buffer switch and focus loss) and formats on save with conform.
  Toggle autosave with `<leader>uW` (or `vim.g.autosave = false` / `vim.b.autosave = false`),
  formatting with `<leader>uf` (buffer) / `<leader>uF` (global).

Existing files are never overwritten: they move to `<file>.gdaas-bak`, and
`gdaas unlink` puts them back. Your name and email stay in `~/.gitconfig`; the
repo's git settings are *included* from it.

`claude` links `config/claude/statusline.sh` to `~/.claude/statusline.sh` and,
with `jq` installed, sets `statusLine` in `~/.claude/settings.json` (created if
missing; other keys untouched). A `statusLine` you already have is left alone
with a note. Without `jq` it prints the line to add. `gdaas unlink claude`
removes the key again only if it points at the script and nothing is left at
that path.

`gdaas update` does not pull when `~/.gdaas` has local changes. Two things write
into it through the links: `:Lazy update` in nvim (`config/nvim/lazy-lock.json`)
and `p10k configure` (`config/p10k.zsh`). Commit them, or
`git -C ~/.gdaas stash`, before updating.

## Uninstall

```sh
gdaas unlink                 # restores the files that were moved to <file>.gdaas-bak
```

Then delete the two GDaaS lines at the top of `~/.zshrc` (`gdaas unlink` does
not touch `.zshrc`; the original is in `~/.zshrc.gdaas-bak`) and remove
`~/.gdaas`, `~/.config/gdaas`, `~/.local/state/gdaas` and, if you like, the
tools in `~/.local/bin` and `~/.local/share/zinit`.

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
different platform, treesitter parsers and Mason tools are left out. Even on
the same platform, Mason tools are not all bundled: the headless plugin restore
installs only `shfmt`; LSP servers and other Mason tools need the network the
first time nvim wants them.

When the machine later gets internet, `gdaas update` leaves offline mode.

## Developing

- Unit tests: `zsh tests/unit.zsh [pattern]`
- End to end (Docker): `tests/e2e.sh ubuntu|debian|arch|fedora|nosudo|airgap`
- Pin tool versions: `zsh scripts/pin-versions.zsh [tool=version ...]`, then commit `lib/versions.zsh`.
- Neovim plugin versions come from `config/nvim/lazy-lock.json`; `:Lazy update` in nvim rewrites it, then commit.
