# Work machine cleanup (one-off, delete when done)

Instructions for a Claude Code agent on the **work desktop**. The dotfiles repo
(`~/dotfiles`, remote `github.com:emilhasslof/dotfiles`) was consolidated on the
home machine on 2026-11-26:

- `master` is now the only branch. It is the old `snapshot-work` branch plus the
  cleanup commits (GitHub's old `master` was already part of it, so this was a
  normal fast-forward). `snapshot-work` and `snapshot-private` were deleted from GitHub.
- The old branches are kept as tags: `archive/master-old`,
  `archive/snapshot-private`, `archive/origin-master`. Don't delete them.
- Git config is **no longer tracked** (per machine, in `~/.gitconfig`).
- herdr moved to the normal stow layout: `herdr/.config/herdr/config.toml`,
  stowed with `--no-folding`.
- The nvim config is tracked again (it was gitignored on `snapshot-work`).
  The user said the work machine's nvim config does **not** need a backup; the
  tracked one may overwrite it.

Ask the user before anything that discards work you can't see in git history.
Never force-push, and don't touch branches other than `master`.

## 1. Check for local work first

```bash
cd ~/dotfiles
git status
git log --oneline origin/snapshot-work..HEAD 2>/dev/null   # local commits not yet pushed
```

If there are uncommitted changes or unpushed commits to tracked files, show them
to the user and ask what to keep before step 2. Untracked files under
`nvim/.config/nvim/` don't need to be kept.

## 2. Switch to the new master

```bash
git fetch --prune --tags
git switch master 2>/dev/null || git switch -c master origin/master
git reset --hard origin/master
git branch --set-upstream-to=origin/master master
git branch -D snapshot-work snapshot-private 2>/dev/null
git branch -a   # expect only master and origin/master (+ origin/HEAD)
```

Expected side effects, all fine:
- `~/.config/tmux/tmux-3.4/` and the tmux tarballs get deleted (accidental commit).
- `.obsidian/` and `btop/.config/btop/btop.log` get deleted (no longer tracked).
- "unable to rmdir … tmux/.config/tmux/plugins/…: Directory not empty" warnings:
  the TPM plugin clones stay and are now gitignored.

## 3. Git config: move it out of the repo

The git package was removed. On this machine `~/.config/git` may be a symlink into
`~/dotfiles/git/.config/git`, whose files used to be gitignored and will now show
up as **untracked**. They contain the work identity and must not be committed.

```bash
ls -la ~/.config/git ~/.gitconfig 2>&1; ls -la ~/dotfiles/git 2>&1
```

If `~/.config/git` links into the repo: remove the link, copy the files to a real
`~/.config/git/` folder (`cp -a` from `~/dotfiles/git/.config/git/`), verify with
`git config --global --list --show-origin`, then delete `~/dotfiles/git/`.
Moving the settings into `~/.gitconfig` is also fine; check with the user if unsure.

## 4. herdr: switch to the stow layout

Previously `~/.config/herdr` was most likely a symlink to `~/dotfiles/herdr`.

```bash
ls -la ~/.config/herdr
```

If it is a symlink into the repo:
1. Stop herdr (`herdr server stop`, or close it).
2. `rm ~/.config/herdr` (removes the link only), then `mkdir ~/.config/herdr`.
3. Optional, keeps saved workspaces: `cp ~/dotfiles/herdr/session.json ~/.config/herdr/`
4. `cd ~/dotfiles && stow -v --no-folding herdr`
5. `herdr config check` should print `config: ok`.
6. Delete the leftover runtime files at the top of `~/dotfiles/herdr/` (logs,
   `session.json`, sockets, `.plugins.lock`, `release-notes.json`). Keep
   `~/dotfiles/herdr/.config/`.

## 5. Verify

```bash
cd ~/dotfiles
git status --short          # should be empty apart from this note's deletion later
stow -n -v -R bash zsh tmux starship ghostty bin nvim lazygit btop   # dry run, report conflicts
zsh -n zsh/.zshrc
nvim --headless +q          # LazyVim should start without errors
```

Report anything unexpected in `git status` to the user instead of committing it.
Tell the user about two behavior changes:
- zsh now auto-attaches to tmux (`DOTFILES_NO_TMUX=1` in `~/.zshrc.local` turns it off).
- tmux-continuum session restore now actually turns on (a typo used to disable it).

## 6. Finish

```bash
git rm WORK-MACHINE-CLEANUP.md
git commit -m "Remove work machine cleanup note"
git push origin master
```
