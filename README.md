# dotfiles

Portable terminal/CLI environment, self-contained and OS-agnostic
(Arch/Omarchy, Ubuntu, and macOS). Managed with [GNU Stow](https://www.gnu.org/software/stow/).

## What's here

Each top-level folder is a **Stow package** whose inner tree mirrors `$HOME`:

| Package    | Links to                          | Contents |
|------------|-----------------------------------|----------|
| `bash`     | `~/.bashrc`                        | self-contained shell config (no Omarchy dependency) |
| `zsh`      | `~/.zshrc`                         | portable Zsh config, completion, history, and tool setup |
| `tmux`     | `~/.config/tmux/tmux.conf`         | prefix `C-j`, vi copy, portable clipboard, Nord status bar, resurrect/continuum |
| `starship` | `~/.config/starship.toml`          | prompt |
| `ghostty`  | `~/.config/ghostty/config`         | terminal (Onenord base theme, JetBrainsMono Nerd Font 14) |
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
exec bash               # reload Bash (or: exec zsh for Zsh)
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

- **Git config is not tracked.** Work and home need different identities and
  settings, so keep git config per machine in `~/.gitconfig`.
- **Machine-only shell tweaks:** create `~/.bashrc.local` or `~/.zshrc.local`
  (git-ignored); each is sourced automatically at the end of its shell's config.
  Keep work-specific paths, aliases, and token loading there, not in the tracked
  configs.

## Adopt an existing Zsh setup

Keep portable settings in `zsh/.zshrc` and move machine-specific settings into
`~/.zshrc.local`. Back up an existing `~/.zshrc` before linking the package:

```bash
cd ~/dotfiles
mv ~/.zshrc ~/.zshrc.pre-dotfiles-$(date +%Y%m%d-%H%M%S).bak
stow -t "$HOME" zsh
exec zsh
```

Edits to `~/.zshrc` now update the repository through the symlink; local overrides
stay on that machine. Bootstrap also backs up existing regular config files
before linking, but does not split their contents into local overrides for you.
Neither bootstrap nor Stow changes your default login shell.

## Notes / caveats

- **tmux plugins** are managed by [TPM](https://github.com/tmux-plugins/tpm), which
  bootstrap does not install. Clone it with
  `git clone https://github.com/tmux-plugins/tpm ~/.tmux/tpm`, then press
  `prefix + I` inside tmux. Plugins land in `~/.config/tmux/plugins/` (git-ignored).
- **Folded links:** when a target folder doesn't exist yet, Stow links the whole folder (e.g.
  `~/.config/tmux` → the repo), so anything an app writes there lands in the repo.
  Runtime files are listed in `.gitignore`; check `git status` before committing.
- **herdr is stowed `--no-folding`** and `bootstrap.sh` pre-creates
  `~/.config/herdr`. herdr keeps sockets, logs and `session.json` beside
  `config.toml`; without both guards stow would link the whole directory and
  herdr would write that runtime state into this git tree.
- **herdr is not installed by `bootstrap.sh`** (no pacman/apt/brew package) —
  install it separately; the package only supplies the config. Its keys mirror
  tmux (prefix `C-j`); validate edits with `herdr config check`.
- **Ghostty** has no official apt package; on Ubuntu use a community build or
  fall back to kitty. Everything else installs cleanly on both distros.
- On Ubuntu, `bat`→`batcat` and `fd`→`fdfind`; `bootstrap.sh` adds `~/.local/bin`
  shims so the normal names work. (brew keeps the normal names, so macOS is unaffected.)
- **macOS** needs a modern bash (`brew install bash`); the config uses bash 4+ features.
  Clipboard uses the native `pbcopy`/`pbpaste` (the shims `exec` them on Darwin), and
  the Linux-only `open()`/completion/fzf paths are OS-guarded so nothing clobbers native
  tools. Ghostty installs via `brew install --cask ghostty`.
