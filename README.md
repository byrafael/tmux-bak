# tmux Environment Backup

This directory contains a full snapshot of your tmux environment for easy re-installation on a new machine.

## What's Included

| File | Purpose |
|------|---------|
| `install_tmux_env.sh` | One-shot installer script |
| `tmux.conf.local` | Your custom Oh My Tmux configuration (themes, keybinds, plugins, status bar) |

## What It Installs

1. **tmux** — via Homebrew (macOS) or apt/yum/pacman (Linux)
2. **Oh My Tmux!** — cloned to `~/.local/share/tmux/oh-my-tmux/`, symlinked to `~/.config/tmux/tmux.conf`
3. **Your custom config** — copied to `~/.config/tmux/tmux.conf.local`
4. **TPM** — Tmux Plugin Manager cloned to `~/.config/tmux/plugins/tpm`
5. **Plugins** — runs TPM plugin installation (includes `tmux-resurrect` from your config)
6. **Nerd Fonts** — downloads and installs:
   - JetBrainsMono Nerd Font
   - FiraCode Nerd Font
7. **Shell integration** (optional) — offers to add the Warp terminal auto-attach snippet to `~/.zshrc`

## Quick Start

```bash
# On a new machine, clone/copy this directory, then run:
./install_tmux_env.sh
```

After running:
1. Restart your terminal
2. Start tmux: `tmux new-session -A -s main`
3. In tmux, press `<prefix> + I` to ensure all plugins are loaded
4. Set your terminal font to **JetBrainsMono Nerd Font** or **FiraCode Nerd Font**

## Your Setup Details

- **Prefix**: `Ctrl+b` (default) + `Ctrl+a` (GNU Screen compatible)
- **Mouse mode**: Enabled
- **Theme**: Custom dark theme with yellow/pink/green accents
- **Status bar**: Nerd Font icons (, , , , , , etc.)
- **Plugins**: `tmux-resurrect` (session saving/restoring)
- **Keybinds**: Custom `m` toggle for mouse, `e` for config edit, `r` for reload

## Updating This Backup

If you change your tmux config later, re-run the export from your main machine:

```bash
cp ~/.config/tmux/tmux.conf.local ./tmux-backup/
```

## Notes

- You had **120+ Powerline fonts** installed. This script installs the two primary **Nerd Fonts** (JetBrainsMono + FiraCode) which supersede most Powerline use cases. If you need the full legacy Powerline font pack, install it separately from [powerline/fonts](https://github.com/powerline/fonts).
- The installer is idempotent — safe to re-run.
