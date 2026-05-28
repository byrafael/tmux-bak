#!/usr/bin/env bash
#
# Full tmux environment installer
# Exports oh-my-tmux, custom config, TPM plugins, Nerd Fonts, and shell integration
#
set -euo pipefail

# --- Colors ---------------------------------------------------------------
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# --- Paths ----------------------------------------------------------------
TMUX_CONF_DIR="${HOME}/.config/tmux"
TMUX_LOCAL_SHARE="${HOME}/.local/share/tmux"
OH_MY_TMUX_DIR="${TMUX_LOCAL_SHARE}/oh-my-tmux"
TPM_DIR="${TMUX_CONF_DIR}/plugins/tpm"

# --- Helpers --------------------------------------------------------------
info() { echo -e "${BLUE}==>${NC} $*"; }
ok()   { echo -e "${GREEN}✓${NC}  $*"; }
warn() { echo -e "${YELLOW}!${NC}  $*"; }
err()  { echo -e "${RED}✗${NC}  $*"; }

command_exists() { command -v "$1" >/dev/null 2>&1; }

# Detect OS
OS=""
if [[ "$OSTYPE" == "linux-gnu"* ]]; then
    OS="linux"
elif [[ "$OSTYPE" == "darwin"* ]]; then
    OS="macos"
else
    warn "Unknown OS: $OSTYPE. Some steps may need manual adjustment."
    OS="unknown"
fi

# --- 1. Install tmux ------------------------------------------------------
info "Checking tmux installation..."
if command_exists tmux; then
    ok "tmux already installed: $(tmux -V)"
else
    info "Installing tmux..."
    if [[ "$OS" == "macos" ]]; then
        if command_exists brew; then
            brew install tmux
        else
            err "Homebrew not found. Install it first: https://brew.sh"
            exit 1
        fi
    elif [[ "$OS" == "linux" ]]; then
        if command_exists apt-get; then
            sudo apt-get update && sudo apt-get install -y tmux
        elif command_exists yum; then
            sudo yum install -y tmux
        elif command_exists pacman; then
            sudo pacman -S --noconfirm tmux
        else
            err "No supported package manager found. Install tmux manually."
            exit 1
        fi
    fi
    ok "tmux installed: $(tmux -V)"
fi

# --- 2. Install oh-my-tmux ------------------------------------------------
info "Setting up Oh My Tmux!..."
mkdir -p "${TMUX_CONF_DIR}" "${TMUX_LOCAL_SHARE}"

if [[ -d "${OH_MY_TMUX_DIR}/.git" ]]; then
    warn "oh-my-tmux already exists at ${OH_MY_TMUX_DIR}. Pulling latest..."
    git -C "${OH_MY_TMUX_DIR}" pull --ff-only
else
    git clone https://github.com/gpakosz/.tmux.git "${OH_MY_TMUX_DIR}"
fi

# Remove legacy ~/.tmux.conf if present — it takes priority over the XDG path
# and would prevent oh-my-tmux from loading.
if [[ -f "${HOME}/.tmux.conf" && ! -L "${HOME}/.tmux.conf" ]]; then
    mv "${HOME}/.tmux.conf" "${HOME}/.tmux.conf.bak"
    warn "Backed up existing ~/.tmux.conf to ~/.tmux.conf.bak (it would override oh-my-tmux)"
elif [[ -L "${HOME}/.tmux.conf" ]]; then
    rm "${HOME}/.tmux.conf"
    warn "Removed legacy ~/.tmux.conf symlink"
fi

# Symlink the main config
if [[ -L "${TMUX_CONF_DIR}/tmux.conf" ]]; then
    rm "${TMUX_CONF_DIR}/tmux.conf"
fi
ln -sf "${OH_MY_TMUX_DIR}/.tmux.conf" "${TMUX_CONF_DIR}/tmux.conf"
ok "oh-my-tmux linked: ${TMUX_CONF_DIR}/tmux.conf -> ${OH_MY_TMUX_DIR}/.tmux.conf"

# --- 3. Install custom tmux.conf.local ------------------------------------
info "Installing custom tmux.conf.local..."
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ -f "${SCRIPT_DIR}/tmux.conf.local" ]]; then
    cp -f "${SCRIPT_DIR}/tmux.conf.local" "${TMUX_CONF_DIR}/tmux.conf.local"
    ok "Custom tmux.conf.local installed."
else
    warn "tmux.conf.local not found next to this script. Skipping custom config copy."
    warn "You may need to manually create ${TMUX_CONF_DIR}/tmux.conf.local"
fi

# --- 4. Install TPM (Tmux Plugin Manager) ---------------------------------
info "Setting up TPM..."
if [[ -d "${TPM_DIR}/.git" ]]; then
    warn "TPM already exists. Pulling latest..."
    git -C "${TPM_DIR}" pull --ff-only
else
    git clone https://github.com/tmux-plugins/tpm "${TPM_DIR}"
fi
ok "TPM installed at ${TPM_DIR}"

# --- 5. Install plugins via TPM -------------------------------------------
info "Installing tmux plugins (this may take a moment)..."
# tmux needs to be started to install plugins, but we can force it non-interactively
"${TPM_DIR}/bin/install_plugins" || true

# Also source the config to trigger TPM
if tmux source "${TMUX_CONF_DIR}/tmux.conf" 2>/dev/null; then
    ok "Plugins installed via TPM."
else
    warn "Could not auto-install plugins. Open tmux and press <prefix> + I to install."
fi

# --- 6. Install Nerd Fonts ------------------------------------------------
info "Installing Nerd Fonts..."

install_nerd_font() {
    local font_name="$1"
    local font_url="$2"
    local dest_dir=""
    local temp_dir=""

    if [[ "$OS" == "macos" ]]; then
        dest_dir="${HOME}/Library/Fonts"
    else
        dest_dir="${HOME}/.local/share/fonts"
        mkdir -p "$dest_dir"
    fi

    temp_dir=$(mktemp -d)
    trap "rm -rf ${temp_dir}" RETURN

    info "  Downloading ${font_name}..."
    curl -fLo "${temp_dir}/${font_name}.zip" "$font_url"

    unzip -q "${temp_dir}/${font_name}.zip" -d "${temp_dir}/extracted"

    # Find and install .ttf and .otf files
    find "${temp_dir}/extracted" -type f \( -name "*.ttf" -o -name "*.otf" \) -exec cp {} "${dest_dir}/" \;

    ok "  ${font_name} installed to ${dest_dir}"
}

# JetBrainsMono Nerd Font
JBM_URL="https://github.com/ryanoasis/nerd-fonts/releases/download/v3.2.1/JetBrainsMono.zip"
if ! fc-list 2>/dev/null | grep -qi "jetbrainsmono.*nerd"; then
    install_nerd_font "JetBrainsMono" "$JBM_URL"
else
    ok "JetBrainsMono Nerd Font already detected."
fi

# FiraCode Nerd Font
FC_URL="https://github.com/ryanoasis/nerd-fonts/releases/download/v3.2.1/FiraCode.zip"
if ! fc-list 2>/dev/null | grep -qi "firacode.*nerd"; then
    install_nerd_font "FiraCode" "$FC_URL"
else
    ok "FiraCode Nerd Font already detected."
fi

# Refresh font cache on Linux
if [[ "$OS" == "linux" ]] && command_exists fc-cache; then
    fc-cache -f
fi

# --- 7. Optional: Warp terminal auto-attach -------------------------------
info "Checking shell integration..."
ZSHRC="${HOME}/.zshrc"
WARP_SNIPPET=$(cat <<'EOF'

# Auto-attach to tmux in new Warp sessions
_warp_tmux_launch() {
    [[ -n "$WARP_IS_LOCAL_SHELL_SESSION" && -z "$TMUX" ]] || return
    add-zsh-hook -d precmd _warp_tmux_launch
    exec tmux new-session -A -s zsh
}
add-zsh-hook precmd _warp_tmux_launch
EOF
)

if [[ -f "$ZSHRC" ]]; then
    if grep -q "_warp_tmux_launch" "$ZSHRC" 2>/dev/null; then
        ok "Warp tmux auto-attach already present in .zshrc"
    else
        warn "Warp tmux auto-attach snippet not found in .zshrc."
        read -rp "Add it now? [y/N]: " answer
        if [[ "$answer" =~ ^[Yy]$ ]]; then
            echo "$WARP_SNIPPET" >> "$ZSHRC"
            ok "Added Warp tmux auto-attach to .zshrc"
        fi
    fi
else
    warn ".zshrc not found. Skipping shell integration."
fi

# --- Done -----------------------------------------------------------------
echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  tmux environment setup complete!${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo "Next steps:"
echo "  1. Restart your terminal (or run: tmux new-session -A -s main)"
echo "  2. In a tmux session, press <prefix> + I to install/refresh plugins"
echo "  3. Set your terminal font to 'JetBrainsMono Nerd Font' or 'FiraCode Nerd Font'"
echo ""

# --- Reload/restart tmux --------------------------------------------------
read -rp "Apply the new config now? [y/N]: " restart_answer
if [[ "$restart_answer" =~ ^[Yy]$ ]]; then
    if [[ -n "${TMUX:-}" ]]; then
        # Soft reload: set the env vars oh-my-tmux needs, then source the config.
        # This is the programmatic equivalent of prefix+r, no server kill needed.
        info "Attempting soft reload (no server kill)..."
        tmux set-environment -g TMUX_CONF        "${TMUX_CONF_DIR}/tmux.conf"
        tmux set-environment -g TMUX_CONF_LOCAL  "${TMUX_CONF_DIR}/tmux.conf.local"
        tmux set-environment -g TMUX_PROGRAM     "$(command -v tmux)"

        if tmux source "${TMUX_CONF_DIR}/tmux.conf" 2>/dev/null; then
            ok "Config reloaded — no restart needed."
        else
            warn "Soft reload failed."
            read -rp "Kill the server and spawn a fresh session? [y/N]: " kill_answer
            if [[ "$kill_answer" =~ ^[Yy]$ ]]; then
                # Can't attach interactively here — the kill happens async after we die.
                echo "  Your session will be killed in 1 second."
                echo "  Run this to get back in: tmux attach -t main"
                (sleep 1; tmux kill-server; sleep 0.3; tmux new-session -d -s main) &
                disown
            else
                warn "Skipping restart. Run 'tmux kill-server && tmux new-session -A -s main' manually when ready."
            fi
        fi
    else
        # Not in tmux — check if a server is running before blowing it away.
        if tmux list-sessions &>/dev/null; then
            warn "Active tmux sessions detected:"
            tmux list-sessions
            read -rp "Kill the server and start fresh? [y/N]: " kill_answer
            if [[ ! "$kill_answer" =~ ^[Yy]$ ]]; then
                warn "Skipping restart. Run 'tmux kill-server && tmux new-session -A -s main' manually when ready."
                exit 0
            fi
            tmux kill-server
        fi

        read -rp "Attach to new 'main' session now? [y/N]: " attach_answer
        if [[ "$attach_answer" =~ ^[Yy]$ ]]; then
            info "Attaching..."
            tmux new-session -A -s main
        else
            tmux new-session -d -s main
            ok "Session 'main' created. Attach with: tmux attach -t main"
        fi
    fi
fi
