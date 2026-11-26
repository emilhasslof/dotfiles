# dotfiles

Portable terminal/CLI environment, self-contained and OS-agnostic
(Arch/Omarchy, Ubuntu, and macOS). Managed with [GNU Stow](https://www.gnu.org/software/stow/).

## What's here

Each top-level folder is a **Stow package** whose inner tree mirrors `$HOME`:

| Package    | Links to                          | Contents |
|------------|-----------------------------------|----------|
| `bash`     | `~/.bashrc`                        | self-contained shell config (no Omarchy dependency) |
| `zsh`      | `~/.zshrc`                         | portable Zsh config (primary shell); `~/.zshrc.local` for machine-only bits |
| `fish`     | `~/.config/fish/{config.fish,fish_plugins}` | fish config, mirrors `bash`; only stowed where fish is installed |
| `tmux`     | `~/.config/tmux/tmux.conf`         | prefix `C-j`, vi copy, portable clipboard |
| `starship` | `~/.config/starship.toml`          | prompt |
| `ghostty`  | `~/.config/ghostty/config`         | terminal (GruvboxDark base theme) |
| `git`      | `~/.config/git/{config,ignore}`    | aliases + identity (override email locally) |
| `bin`      | `~/.local/bin/{pbcopy,pbpaste}`    | clipboard shims (wl-copy/xclip/native) |
| `nvim`     | `~/.config/nvim/`                  | LazyVim config |
| `lazygit`  | `~/.config/lazygit/config.yml`     | tab keybindings (`h`/`l`) |
| `btop`     | `~/.config/btop/btop.conf`         | system monitor (nord theme) |
| `herdr`    | `~/.config/herdr/config.toml`      | agent workspace manager; nord theme, tmux-matched keys |

## Install on a new machine

```bash
git clone <this-repo> ~/dotfiles
cd ~/dotfiles
./bootstrap.sh          # installs tools (pacman / apt / brew) then stows everything
exec bash               # reload the shell
```

## How Stow works (quick reference)

Stow recreates a package's inner tree as **symlinks** under `$HOME`:

```bash
cd ~/dotfiles
stow tmux            # link this package
stow -D tmux         # unlink (remove its symlinks)
stow -R tmux         # restow (fix links after adding/removing files)
stow --adopt tmux    # pull an existing real file into the repo, then link
```

Add a new config by placing the file at its `$HOME`-relative path inside a
package (e.g. `btop/.config/btop/btop.conf`), then `stow btop`.

## Per-machine differences

- **Git email at work:** create `~/.config/git/config.local` (git-ignored):
  ```ini
  [user]
      email = you@company.com
  ```
- **Machine-only shell tweaks:** create `~/.bashrc.local` or `~/.zshrc.local` (git-ignored); it's
  sourced automatically at the end of `.bashrc`.
- **Machine-only fish tweaks:** create `~/.config/fish/config.local.fish`
  (git-ignored); it's sourced automatically at the end of `config.fish`.

## Notes / caveats

- **fish is opt-in.** `bootstrap.sh` never *installs* fish; it only adds the
  `fish` package to the stow list when a `fish` binary is already present, so
  bash-only machines are untouched. To adopt it later: install fish, then
  `cd ~/dotfiles && stow fish`.
- **fish and bash are deliberately duplicated.** fish is not POSIX, so it cannot
  source `.bashrc`; `config.fish` re-states the same `EDITOR`/`PATH`/alias setup
  in fish syntax. Change one, change the other.
- `$EDITOR` resolves to the first of `nvim`/`vim`/`vi` that actually exists —
  tools like yazi, git and sudoedit expand `$EDITOR` literally and Arch ships no
  `vi`, so a hardcoded fallback there fails with exit 127.
- Only `config.fish` and `fish_plugins` are tracked. `functions/`,
  `completions/`, `conf.d/` and `fish_variables` are fisher/fish generated state
  — reinstall them on a new box with `fisher update`.

- **herdr keys mirror tmux.** The prefix is `C-j` and, where herdr's default
  differs from tmux, *both* keys are bound (e.g. reload is `prefix+R` **and**
  `prefix+r`). Only two true overrides exist: `prefix` (herdr allows exactly
  one) and `resize_mode`, moved to `prefix+C-r` so tmux's `prefix+r` reload can
  have its key. Beware the naming inversion: herdr's `split_vertical` is tmux's
  `%` (pane to the right) and `split_horizontal` is tmux's `"` (pane below).
  Validate edits with `herdr config check`; herdr only reports collisions
  between bindings the file states explicitly, which is why `config.toml` also
  restates the bindings that already match tmux.
- **herdr is stowed `--no-folding`** and `bootstrap.sh` pre-creates
  `~/.config/herdr`. herdr keeps sockets, logs and `session.json` beside
  `config.toml`; without both guards stow would link the whole directory and
  herdr would write that runtime state into this git tree.
- **herdr is not installed by `bootstrap.sh`** (no pacman/apt/brew package) —
  install it separately; the package only supplies the config.
- **Ghostty** has no official apt package; on Ubuntu use a community build or
  fall back to kitty. Everything else installs cleanly on both distros.
- On Ubuntu, `bat`→`batcat` and `fd`→`fdfind`; `bootstrap.sh` adds `~/.local/bin`
  shims so the normal names work. (brew keeps the normal names, so macOS is unaffected.)
- **macOS** needs a modern bash (`brew install bash`); the config uses bash 4+ features.
  Clipboard uses the native `pbcopy`/`pbpaste` (the shims `exec` them on Darwin), and
  the Linux-only `open()`/completion/fzf paths are OS-guarded so nothing clobbers native
  tools. Ghostty installs via `brew install --cask ghostty`.
