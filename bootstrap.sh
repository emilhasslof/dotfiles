#!/usr/bin/env bash
# bootstrap.sh — set up this machine from the dotfiles repo.
#   1. install the CLI toolset (works on Arch/pacman and Ubuntu/apt)
#   2. stow the config packages into $HOME
#
# Safe to re-run. Installs are idempotent; stow won't clobber non-symlinks.
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKAGES=(bash zsh tmux starship ghostty git bin nvim lazygit btop herdr)

# --- detect package manager -------------------------------------------------
if   command -v pacman  >/dev/null; then PM=pacman
elif command -v apt-get >/dev/null; then PM=apt
elif command -v brew    >/dev/null; then PM=brew
else echo "Unsupported system: need pacman, apt, or brew." >&2; exit 1
fi
echo "==> Package manager: $PM"

pac()   { sudo pacman -S --needed --noconfirm "$@"; }
aptin() { sudo apt-get install -y "$@"; }
brewin() { brew install "$@"; }
have()  { command -v "$1" >/dev/null 2>&1; }

# The fish package is linked ONLY on machines that already have fish installed.
# bootstrap never installs fish, so a bash-only box is left completely untouched.
if have fish; then
  PACKAGES+=(fish)
  echo "==> fish detected: will stow the fish package too"
else
  echo "==> fish not installed: skipping the fish package"
fi

mkdir -p "$HOME/.local/bin"

# herdr writes runtime state (herdr.sock, *.log, session.json) into
# ~/.config/herdr. Create the dir up front so stow links config.toml *into* it
# instead of folding the whole directory into one symlink at the repo — which
# would make herdr drop its sockets and logs inside this git tree.
mkdir -p "$HOME/.config/herdr"

# ---------------------------------------------------------------------------
# 1. Packages available in both distros' repos under (mostly) the same name
# ---------------------------------------------------------------------------
echo "==> Installing base packages"
if [ "$PM" = pacman ]; then
  pac git zsh tmux ripgrep fzf bash-completion stow wl-clipboard xclip \
      eza zoxide bat fd starship lazygit fastfetch neovim ghostty tealdeer

elif [ "$PM" = brew ]; then
  brew update
  # brew keeps normal binary names (bat/fd), so no batcat/fdfind fixups needed.
  # No wl-clipboard/xclip: macOS has native pbcopy/pbpaste (the shims exec them).
  brewin git zsh tmux ripgrep fzf bash-completion@2 stow \
         eza zoxide bat fd starship lazygit fastfetch neovim mise tealdeer
  brew install --cask ghostty || echo "!! ghostty cask failed; install manually or use another terminal."
  brew install --cask font-jetbrains-mono-nerd-font || echo "!! nerd font cask failed; install a JetBrainsMono Nerd Font manually."

else   # apt
  sudo apt-get update
  aptin git zsh tmux ripgrep fzf bash-completion stow wl-clipboard xclip \
        zoxide bat fd-find fastfetch neovim tealdeer
  # --- Ubuntu binary-name fixups ------------------------------------------
  # bat installs as `batcat`, fd as `fdfind`; add friendly names on PATH.
  have batcat && ln -sf "$(command -v batcat)" "$HOME/.local/bin/bat"
  have fdfind && ln -sf "$(command -v fdfind)" "$HOME/.local/bin/fd"
  # --- eza: in newer Ubuntu 'universe'; fall back to cargo if missing -----
  aptin eza 2>/dev/null || echo "!! eza not in apt; install via 'cargo install eza' or the eza apt repo."
  # --- starship: not in apt → official installer --------------------------
  have starship || curl -sS https://starship.rs/install.sh | sh -s -- -y
  # --- lazygit: not in apt → GitHub release binary ------------------------
  if ! have lazygit; then
    ver="$(curl -sL https://api.github.com/repos/jesseduffield/lazygit/releases/latest \
           | grep -Po '"tag_name": *"v\K[^"]*')"
    curl -sL "https://github.com/jesseduffield/lazygit/releases/latest/download/lazygit_${ver}_Linux_x86_64.tar.gz" \
      | tar -xz -C "$HOME/.local/bin" lazygit
  fi
  # --- ghostty: no official apt package -----------------------------------
  have ghostty || cat <<'EOF'
!! Ghostty has no official apt package. Options on Ubuntu:
     - community .deb / build: https://ghostty.org/docs/install/binary
     - or keep using kitty (already configured) as a fallback.
   Skipping ghostty install; everything else continues.
EOF
fi

# --- mise: same installer everywhere ---------------------------------------
have mise || curl -sSf https://mise.run | sh

# --- clipboard shims are executable ----------------------------------------
chmod +x "$DOTFILES"/bin/.local/bin/pbcopy "$DOTFILES"/bin/.local/bin/pbpaste

# ---------------------------------------------------------------------------
# 2. Stow the config packages
# ---------------------------------------------------------------------------
echo "==> Stowing packages into \$HOME"
cd "$DOTFILES"

# Fresh distros ship a default ~/.bashrc (and similar), which makes `stow` abort
# that package. Back up any pre-existing NON-symlink file we're about to provide.
_ts=$(date +%Y%m%d-%H%M%S)
for pkg in "${PACKAGES[@]}"; do
  [ -d "$pkg" ] || continue
  while IFS= read -r -d "" _rel; do
    _rel=${_rel#./}
    _t="$HOME/$_rel"
    if [ -e "$_t" ] && [ ! -L "$_t" ] && [ ! -d "$_t" ]; then
      mv "$_t" "$_t.pre-dotfiles-$_ts.bak"
      echo "   backed up ~/$_rel -> ~/$_rel.pre-dotfiles-$_ts.bak"
    fi
  done < <(cd "$pkg" && find . -type f -print0)
done

for pkg in "${PACKAGES[@]}"; do
  [ -d "$pkg" ] || continue
  # --no-folding for herdr: never let a whole dir become one symlink (see above).
  _stow_opts=(-v -t "$HOME")
  if [ "$pkg" = herdr ]; then _stow_opts+=(--no-folding); fi
  if stow "${_stow_opts[@]}" "$pkg"; then
    echo "   linked: $pkg"
  else
    echo "!! stow conflict on '$pkg' — a real file already exists at the target."
    echo "   Resolve by moving it aside, or re-run:  stow --adopt -t \$HOME $pkg"
  fi
done

echo
echo "==> Done. Open a new shell (or: exec bash) to load everything."
echo "    Set a work git email in ~/.config/git/config.local if needed."
