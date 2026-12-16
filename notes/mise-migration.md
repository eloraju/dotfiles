# Migration plan: stow → mise

Replace `stow`, the `setup` script, the `pkgs` / `pkgs-linux` lists and
`nvm` / `pyenv` / `rustup` with mise (`[tools]`, `[dotfile_groups]`,
`[bootstrap]`). Written 2026-12-15 against mise 2026.12.5.

Each phase leaves the machine in a working state and can be stopped after.
Phases 1–2 keep stow; phase 3 is the actual switch.

## Target state

```
dotfiles/
├── bootstrap            # curl-able script, served via dotfiles.mursunet.run
├── mise/                # becomes ~/.config/mise (linked as a whole directory)
│   ├── miserc.toml      # auto_env = true
│   ├── config.toml      # tools, groups, packages, shared group list
│   ├── config.macos.toml
│   └── config.linux.toml
├── shared/              # group "shared"  → ~   (both OSes)
├── mac/                 # group "mac"     → ~   (macOS only)
└── linux/               # group "linux"   → ~   (Linux only)
```

Removed at the end: `setup`, `pkgs`, `pkgs-linux`, and `stow` / `nvm` /
`rustup` as installed packages.

The mise config lives in a top-level `mise/` directory, not in
`shared/dot-config/mise/`. `mise bootstrap --config-dir` links `~/.config/mise`
as one directory, and a group may not place files inside a directory that is
linked as a whole.

## How the OS split works

Groups have no OS key. The split comes from platform config files, which mise
loads automatically when `auto_env` is on:

```toml
# mise/miserc.toml — must be here, auto_env has no effect in config.toml
auto_env = true
```

```toml
# mise/config.toml
[settings]
dotfiles.root = "~/repos/dotfiles"   # group roots are relative to this

[dotfile_groups.shared]              # root defaults to the group name
dot_prefix = true                    # dot-config → .config, like stow --dotfiles
[dotfile_groups.mac]
dot_prefix = true
[dotfile_groups.linux]
dot_prefix = true

[bootstrap]
dotfile_groups = ["shared"]          # fallback; without a list every declared group applies
```

```toml
# mise/config.macos.toml
[bootstrap]
dotfile_groups = ["shared", "mac"]   # replaces the base list, so repeat "shared"
```

```toml
# mise/config.linux.toml
[bootstrap]
dotfile_groups = ["shared", "linux"]
```

Tested in a throwaway home on macOS: with `auto_env` on, `shared` and `mac`
were linked and `linux` was skipped; with it off, only `shared` applied and
mise warned about the ignored `config.macos.toml`. The Linux side is the same
mechanism but has not been run.

`auto_env` becomes the default in mise 2027.6.0.

## Phase 1 — mise config into the repo, runtimes into `[tools]`

Still on stow. Low risk, reversible by deleting the link.

1. Create `mise/config.toml` from the current `~/.config/mise/config.toml`
   (`rust`, `npm:typescript-language-server`) and add `node` and `python`.
2. Replace `~/.config/mise` with a link to `mise/` in the repo (by hand for
   now; phase 4 automates it).
3. `mise install`, then check `node`, `python`, `cargo` resolve to mise.
4. Remove the old managers from the shell config:
   - `mac/dot-config/zshrc-mac`: the two `nvm.sh` lines
   - `shared/dot-config/env:31`: `NVM_DIR`
   - `pkgs`: `nvm`, `rustup`
   - `pyenv` (installed via brew, not referenced in the shell config)
5. Decide what happens to `source "$HOME/.cargo/env"` in `shared/dot-zshenv`
   and `shared/dot-config/zsh/.zshenv` — check whether mise's rust still
   creates `~/.cargo/env` before removing it.

## Phase 2 — declare groups, compare against stow

Nothing is applied yet.

1. Add `miserc.toml`, the group tables and the two platform files as above.
2. Add whole-directory links where new files should appear without a
   re-apply (`symlink-each` only picks up new files on `mise dot apply`):

   ```toml
   [dotfile_groups.shared.entries]
   "~/.config/nvim" = { mode = "symlink" }
   "~/.bin" = { mode = "symlink" }
   ```

   `~/.bin` as a whole-directory link means anything written there lands in
   the repo. `setup` creates `~/.bin` up front to avoid exactly that with
   stow, so decide this one deliberately.
3. Exclude files that should not be deployed (`.gitignore` files inside
   `dot-config/`, `.DS_Store`) with `exclude = [...]` on the group.
4. `mise dot apply --dry-run` and `mise dot status`; compare with what stow
   has linked today. Expect mise to report directories stow linked as a whole.

Things to look at here:

- `~/.local/share/zsh` (history) must stay a real directory outside the repo.
  `symlink-each` never links whole directories, so the `create_dirs` step in
  `setup` should become unnecessary — confirm in the dry run.
- `linux/dot-config/awesome/awesome-wm-widgets` (nested repo) and
  `linux/dot-local/share/fonts`: check they deploy sensibly on Linux.
- No file may exist in two selected groups. `shared` and `mac` / `linux` do
  not overlap today (`ghostty/` exists only in the per-OS trees).

## Phase 3 — switch from stow to mise

1. Commit or stash first; this rewrites links in `$HOME`.
2. `mise dot apply`. The docs say there is no need to unstow first: where
   stow linked a whole directory, mise replaces it with a real directory of
   per-file links.
3. `mise dot status` should show everything applied; open a new shell, tmux
   and nvim to confirm.
4. Repeat on the Linux machine.
5. Remove `stow` from `pkgs`.

Rollback: `mise dot unapply --group shared` (and `mac` / `linux`), then
`./setup -s`.

Everyday commands after the switch:

| Was | Now |
|---|---|
| `./setup -s` | `mise dot apply` |
| `./setup -t` | `mise dot apply --dry-run` |
| `./setup -d` | `mise dot unapply --group <name>` |
| move a file into the repo by hand | `mise dot add --group shared <file>` |
| — | `mise dot status`, `mise dot apply --prune` |

## Phase 4 — packages and the bootstrap script

1. Move `pkgs` and `pkgs-linux` into `[bootstrap.packages]`. A key without a
   prefix uses the first available manager (pacman on Arch, brew on macOS),
   so shared packages need one line each:

   ```toml
   [bootstrap.packages]
   bat = "latest"
   eza = "latest"
   fzf = "latest"
   "pacman:hyprland" = { os = "linux" }
   "brew-cask:ghostty" = { os = "macos" }
   ```

   Packages that mise can install as tools on both OSes (`ripgrep`, `bat`,
   `eza`, `fzf`, …) can go in `[tools]` instead and drop out of this list.
2. mise installs formulae and casks itself; Homebrew is not required and the
   `brew` command will not exist on a fresh Mac. Update:
   - `mac/dot-config/env-mac`: replace `eval "$(/opt/homebrew/bin/brew shellenv)"`
     with `export PATH="/opt/homebrew/bin:$PATH"`
   - `mac/dot-config/zshrc-mac`: replace `$(brew --prefix)` with `/opt/homebrew`
3. Add the `bootstrap` script at the repo root:

   ```bash
   #!/usr/bin/env bash
   set -euo pipefail

   main() {                                  # function wrapper: a cut-off download runs nothing
     local repo="https://github.com/eloraju/dotfiles.git"
     local dir="$HOME/repos/dotfiles"        # must match dotfiles.root

     if ! command -v git >/dev/null; then
       case "$OSTYPE" in
         darwin*) xcode-select --install; echo "Re-run when the Xcode tools are installed"; exit 1 ;;
         linux*)  sudo pacman -S --needed --noconfirm git ;;
       esac
     fi

     command -v mise >/dev/null || curl -fsSL https://mise.run | sh
     export PATH="$HOME/.local/bin:$PATH"
     export MISE_AUTO_ENV=true               # before mise reads any config

     mise bootstrap --from "$repo" --from-dir "$dir" --config-dir mise
   }

   main "$@"
   ```

4. Point `dotfiles.mursunet.run` at the raw file on GitHub (redirect), so the
   script has one home. Run it as:

   ```sh
   bash <(curl -fsSL https://dotfiles.mursunet.run)
   ```

   Not `curl | bash`: without a terminal mise's sudo step fails instead of
   asking for a password.
5. Test on a clean machine or VM, one per OS.
6. Delete `setup`, `pkgs`, `pkgs-linux`.

## Shell completions

Whether completions come along depends on how the software is installed:

| Installed via | Completions |
|---|---|
| `pacman:` / `aur:` | Handled by the package, same as today. |
| `brew-cask:` | mise links the cask's completions into the Homebrew prefix (macOS only). |
| `brew:` formulae | Not stated in the docs. mise uses Homebrew's standard layout and linking, so they should land in `/opt/homebrew/share/zsh/site-functions` — unconfirmed. |
| `[tools]` | Not automatic; mise only puts the tool on `PATH`. |
| mise itself | Not installed by the `mise.run` installer that `bootstrap` uses. |

Rule for deciding where a package goes: anything whose completions matter
stays in `[bootstrap.packages]`; `[tools]` is for runtimes (node, python,
rust) and tools where completions don't matter or the `--tool` form works.

For the two rows that are not automatic:

```sh
mise completion zsh --install                 # mise's own → ~/.local/share/zsh/site-functions/_mise
mise completion zsh --tool <name> --install   # a tool mise installed
```

- `--install` never edits startup files. For zsh it prints an `fpath+=` line
  to add once; put it in `shared/dot-config/zsh/.zshrc` before `compinit`.
- The `--tool` form writes a stub that asks mise for the script on each
  completion, so it follows version changes. It only works for tools whose
  metadata offers a completion source, so not for every tool.
- `~/.local/share/zsh/site-functions` sits next to the zsh history directory
  that must stay out of the repo; it is generated, so leave it unmanaged.

Where this lands in the phases:

- **Phase 1:** after `mise install`, run `mise completion zsh --tool <name>
  --install` for any tool moved into `[tools]` that needs completions.
- **Phase 4:**
  - Add `mise completion zsh --install` to the `bootstrap` script after the
    mise install line, and the `fpath+=` line to `.zshrc`.
  - `zshrc-mac` adds `$(brew --prefix)/share/zsh/site-functions` to `FPATH`.
    Keep the line, with `/opt/homebrew` hardcoded (already listed above).
  - On the clean-machine test, check that completions for a `brew:` formula
    work, which settles the unconfirmed row.

Unaffected: the `eval "$(<tool> completion zsh)"` lines in `.zshrc` (`op`,
`docker`, `pnpm`) and the sourced `npm_completion.zsh` work the same however
the tool is installed.

## Open questions

- **Completions for `brew:` formulae.** Expected to be linked into the prefix
  like Homebrew does, but the docs only say so for casks.

- **AUR (settled).** The key is `"aur:<name>"`. mise does not install the
  helper: `paru` or `yay` and `base-devel` must exist first, so the
  `bootstrap` script installs them. mise runs the helper with `--noconfirm`,
  so PKGBUILDs are not shown for review.
- **Which Linux packages are AUR-only.** An unprefixed key uses pacman and
  fails if the package is not in the official repos; mise does not fall back
  to AUR. `fabric-ai`, `opencode` and `wiremix` need checking with
  `pacman -Si <name>` on the Linux machine.
- **`oh-my-posh` on Arch.** Declared as `aur:oh-my-posh-bin` on the
  assumption that it is not in the official repos; confirm on the Linux
  machine.
- **`[dotfiles]` entry vs group on the same path.** Not documented which wins;
  avoid the combination.
- **Private repo.** The script assumes `eloraju/dotfiles` is public.
- **HTTPS remote.** `--from` clones over HTTPS; switch the remote to SSH after
  keys are on the machine.
- **Hardcoded home paths.** `env-mac` and `zshrc-mac` contain
  `/Users/juuso.elo-rauta/...`; replace with `$HOME` while touching them.
- **Maturity.** The dotfiles feature shipped around September 2026. Keep
  `setup` in git history until both machines have run on mise for a while.

## Sources

- https://mise.jdx.dev/dotfiles.html
- https://mise.jdx.dev/dotfiles/groups.html (includes "Coming from GNU Stow")
- https://mise.jdx.dev/dotfiles/managed.html
- https://mise.jdx.dev/configuration/environments.html#platform-environments
- https://mise.jdx.dev/bootstrap.html
- https://mise.jdx.dev/bootstrap/packages/
