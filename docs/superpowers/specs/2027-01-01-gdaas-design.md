# GDaaS (galg-dev as a service) — Design

Date: 2027-01-01
Status: approved in brainstorming, awaiting spec review

## Goal

Replace the hand-maintained `~/.zshrc` with a standalone, customizable repo that,
once sourced from `.zshrc`, configures the shell and installs the machine's
terminal tooling. It must work on any system with zsh (macOS and Linux:
Debian/Ubuntu, Arch, Fedora), including machines without sudo and air-gapped
machines.

## Repo and install locations

- Development repo: `~/Programs/gdaas`, origin `github.com/galgrayzer/gdaas`.
- Installed location: `~/.gdaas`. On other machines it is a clone of the origin;
  on the development machine it is a symlink to `~/Programs/gdaas`.
- `.zshrc` becomes: `source ~/.gdaas/init.zsh` (plus anything the user keeps
  outside the repo).
- A bootstrap script `install.sh` (`curl -fsSL <raw url>/install.sh | zsh`)
  clones to `~/.gdaas`, appends the source line to `.zshrc` if missing, and
  opens a new shell, which triggers the auto-install.

## Technology

Pure zsh. zinit is the plugin engine. Required on the host: `zsh`, `git`,
`curl` (online) or `tar` (air-gapped). `gum` is installed as one of the tools
and used for interactive screens when present.

## Layout

```
gdaas/
  init.zsh              # sourced by .zshrc; orchestrates load order
  install.sh            # one-line bootstrap
  defaults.zsh          # default value of every GDAAS_* variable
  bin/gdaas             # the CLI (dispatches to lib/cmd/*.zsh)
  lib/
    ui.zsh              # colors, spinner, step list, progress bar, box, table
    os.zsh              # OS, distro, package manager, arch, desktop, network detection
    link.zsh            # symlink with backup / restore
    install.zsh         # installer driver (runs installers, summary)
    versions.zsh        # pinned tool versions + sha256 per target
    installers/         # one file per tool: nvim fzf eza bat rg zoxide lazygit gum font base
    cmd/                # one file per CLI subcommand
  modules/              # each loads independently, guarded
    prompt.zsh  plugins.zsh  omz.zsh  history.zsh  completion.zsh
    keybindings.zsh  aliases.zsh  git.zsh  tools.zsh
  config/               # files symlinked into place
    nvim/  p10k.zsh  tmux.conf  gitconfig
  tests/
```

## Customization

- `defaults.zsh` ships the current setup as defaults, so no config file means
  the full current setup.
- `~/.config/gdaas/config.zsh` — plain variables, sourced after defaults and
  before modules. Variables:
  - `GDAAS_MODULES` — modules to load (default: all in `modules/`).
  - `GDAAS_OMZ_PLUGINS` — OMZ snippets (default:
    `git sudo kubectl kubectx command-not-found`). OS-specific plugins
    (`archlinux`) load only on the matching OS.
  - `GDAAS_SKIP_TOOLS` — tools not to install.
  - `GDAAS_LINKS` — configs to link (default: `nvim p10k tmux gitconfig`).
  - `GDAAS_AUTO_INSTALL` — `1` (default) / `0`.
- `~/.config/gdaas/local.zsh` — sourced last; personal aliases, PATH entries
  (bun, kiri, antigravity, magnitude live here, not in the repo).

## Load order (`init.zsh`)

1. p10k instant prompt.
2. `defaults.zsh`, then `~/.config/gdaas/config.zsh` if present.
3. Auto-install: if `~/.local/state/gdaas/installed` is absent, the shell is
   interactive, and `GDAAS_AUTO_INSTALL=1`, run `gdaas install`. If offline
   (quick timeout check), skip and print the `--from <bundle>` hint.
4. Each module in `GDAAS_MODULES`, each sourced through a guard that catches
   failure, skips the module and prints one warning.
5. `~/.config/gdaas/local.zsh` if present.

Modules carry over the current `.zshrc` behaviour (zinit plugins:
syntax-highlighting, completions, autosuggestions, fzf-tab; keybindings;
history options; completion styling; aliases; fzf and zoxide init), with
`compinit` run once and cached daily instead of twice.

## Configs managed (symlinked)

- `config/nvim` → `~/.config/nvim` (copied from the current LazyVim config).
- `config/p10k.zsh` → `~/.p10k.zsh` (current file).
- `config/tmux.conf` → `~/.tmux.conf` (new, minimal).
- `config/gitconfig` → included from `~/.gitconfig` via `[include]` rather than
  replacing it, so `user.name`/`user.email` and machine-specific sections stay
  in the local, uncommitted `~/.gitconfig`.
- Existing files are backed up to `<file>.gdaas-bak`; `gdaas unlink` restores.

## Installer

- Each installer in `lib/installers/` defines `check` (present and at least
  the pinned version) and `install` (pick release asset for OS/arch,
  download, verify sha256, extract to `~/.local/bin`).
- Targets: `darwin-arm64`, `darwin-x86_64`, `linux-x86_64`, `linux-arm64`.
- macOS: Homebrew for everything (installs brew if missing).
- Linux: native package manager (apt, pacman, dnf) only for base packages
  (`git curl unzip tar gcc make`); skipped with a warning if sudo is
  unavailable. All other tools (nvim, fzf, eza, bat, rg, zoxide, lazygit, gum)
  come from GitHub release binaries into `~/.local/bin`, no sudo.
- Nerd Font: installed only when a desktop session is detected (macOS, or
  `$DISPLAY`/`$WAYLAND_DISPLAY` on Linux).
- Versions pinned in `lib/versions.zsh`; `gdaas update --tools` bumps them.
- Per-tool failure does not stop other tools; summary at the end; re-running
  retries only what failed. Success writes the `installed` marker.

## CLI

```
gdaas install [--from <bundle>]          install or repair everything (idempotent)
gdaas update [--tools|--plugins|--self]  pull repo, zinit update, bump tools
gdaas doctor                             check tools, links, font, startup time
gdaas link | unlink                      apply / remove config symlinks
gdaas bundle [--target <target>]         build an air-gapped bundle
gdaas config                             interactive module/plugin toggles
```

### Terminal UI

- `lib/ui.zsh` (pure zsh): colors, spinners, step list (✓ ✗ ⚠ ·), download
  progress bars, boxed headers, aligned tables. Degrades to plain text when
  stdout is not a TTY or `NO_COLOR` is set. Used by install, update, doctor,
  link, bundle, so it works before anything is installed.
- Interactive screens (`gdaas config` checkboxes writing back to
  `config.zsh`, `bundle` target picker) use `gum` when present, else zsh
  `select`.

## Air-gapped bundles

- `gdaas bundle --target <target>` (on an online machine) produces
  `gdaas-bundle-<target>.tar.gz` containing: the repo, a populated zinit home
  (zinit, plugins, OMZ snippets), tool binaries for the target, the Nerd Font,
  and LazyVim plugins (synced with `nvim --headless "+Lazy! sync" +qa` into a
  temporary data dir, then packed).
- Treesitter parsers and Mason packages are included only when the target
  matches the building machine's target; otherwise they are skipped with a
  notice.
- On the air-gapped machine: extract and run `./bin/gdaas install --from .`
  (or `gdaas install --from <file>`). Installs offline and configures zinit and
  lazy.nvim not to check for updates.
- The air-gapped machine must already have `zsh`, `git`, `tar`.

## Error handling

- The shell always loads: guarded modules; missing tools mean fallbacks
  (aliases like `cat=bat` and `l=eza ...` are only set if the tool exists) and
  one grouped hint per session pointing to `gdaas doctor`.
- Symlinks never overwrite silently (backup first).
- Startup target: under 100 ms after install (zinit `wait`, cached compinit,
  instant prompt); `gdaas doctor` reports the measured time.

## Testing

- `tests/run.sh`: Docker matrix — clean Ubuntu, Debian, Arch, Fedora
  (x86_64 and arm64): full install + `gdaas doctor`; a non-root/no-sudo run;
  an air-gapped run (`--network none` with a bundle).
- Unit tests for helpers (OS detection, asset selection, link/backup/restore)
  with plain zsh asserts.
- macOS verified locally.
- GitHub Actions runs the matrix on push.

## Out of scope

- Windows / bash / fish.
- Secrets management.
- Installing system packages on air-gapped machines.
