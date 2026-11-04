# ~/.config/fish/config.fish — portable, self-contained (managed in ~/dotfiles, stow package: fish)
# Mirrors ~/.bashrc, which fish never sources. Every distro- or tool-specific
# bit is guarded so a missing binary/file degrades gracefully instead of erroring.

# --- distro default config (CachyOS/Arch only) ------------------------------
if test -f /usr/share/cachyos-fish-config/cachyos-config.fish
    source /usr/share/cachyos-fish-config/cachyos-config.fish
end

# ---------------------------------------------------------------------------
# Environment
# ---------------------------------------------------------------------------
# First editor actually present wins. Never fall through to a bare `vi`:
# yazi/git/sudoedit expand $EDITOR literally, and Arch has no `vi`.
for _ed in nvim vim vi
    if command -q $_ed
        set -gx EDITOR $_ed
        break
    end
end
set -e _ed
if set -q EDITOR
    set -gx VISUAL $EDITOR
    set -gx SUDO_EDITOR $EDITOR
end

if command -q bat
    set -gx BAT_THEME ansi
    set -gx MANROFFOPT -c
    set -gx MANPAGER "sh -c 'col -bx | bat -l man -p'"   # colorized man pages via bat
end

# ~/.local/bin holds the Ubuntu bat/fd shims and lazygit; fish_add_path is idempotent.
fish_add_path -g $HOME/.local/bin

# Homebrew on Apple Silicon
if test -d /opt/homebrew/bin
    fish_add_path -g /opt/homebrew/bin /opt/homebrew/sbin
end

# nvm is provided by the nvm.fish plugin (fisher install jorgebucaran/nvm.fish);
# the /usr/share/nvm bash script cannot be sourced from fish.

# ---------------------------------------------------------------------------
# Functions
# ---------------------------------------------------------------------------
# y — yazi wrapper that cd's the shell to yazi's last directory on quit.
if command -q yazi
    function y --description 'yazi, leaving the shell in the directory you exit from'
        set tmp (mktemp -t "yazi-cwd.XXXXXX")
        command yazi $argv --cwd-file="$tmp"
        if read -z cwd <"$tmp"; and [ "$cwd" != "$PWD" ]; and test -d "$cwd"
            builtin cd -- "$cwd"
        end
        command rm -f -- "$tmp"
    end
end

# ---------------------------------------------------------------------------
# Interactive-only (aliases must not leak into scripts)
# ---------------------------------------------------------------------------
if status is-interactive
    # overwrite greeting, potentially disabling fastfetch
    function fish_greeting
        # smth smth
    end

    # alias ls='eza -l --color=always --group-directories-first --icons=always' # preferred listing
    command -q bat; and alias cat=bat
end

# --- railway CLI (only where it's installed) --------------------------------
if test -f "$HOME/.railway/env.fish"
    source "$HOME/.railway/env.fish"
end

# --- machine-only tweaks (git-ignored, like ~/.bashrc.local) ----------------
if test -f "$HOME/.config/fish/config.local.fish"
    source "$HOME/.config/fish/config.local.fish"
end
