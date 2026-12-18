#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
# Open as Vault for Obsidian: Linux installer.
#
#   1. Finds Obsidian (Flatpak, Snap, .deb/.rpm/AUR or AppImage).
#   2. Copies the helper files to ~/.local/share/open-as-vault.
#   3. Adds "Open as Obsidian Vault" to every supported file manager it finds:
#      Files (Nautilus), Nemo, Dolphin, Thunar and Caja.
#
# Nothing is installed system-wide and no sudo is needed.

set -euo pipefail

SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RUNTIME_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/open-as-vault"
RUNTIME_FILES=(open-vault.sh vault.py thunar.py)

# shellcheck source=./ui.sh
. "$SCRIPTS_DIR/ui.sh"
# shellcheck source=./detect-obsidian.sh
. "$SCRIPTS_DIR/detect-obsidian.sh"
# shellcheck source=./file-managers.sh
. "$SCRIPTS_DIR/file-managers.sh"

ask_for_obsidian() {
    if [ ! -t 0 ]; then return 1; fi
    note "Obsidian was not found automatically."
    local answer
    read -r -p "   Path to your Obsidian AppImage or program (Enter to cancel): " answer
    answer="${answer%\"}"
    answer="${answer#\"}"
    answer="${answer/#\~/$HOME}"
    if [ -n "$answer" ] && [ -x "$answer" ]; then
        OBSIDIAN_KIND="appimage"
        OBSIDIAN_CMD="$answer"
        OBSIDIAN_ICON="obsidian"
        return 0
    fi
    return 1
}

check_requirements() {
    if [ "$(uname -s)" != "Linux" ]; then
        fail "This installer is for Linux. On a Mac, use the macOS folder."
        exit 1
    fi
    if ! command -v python3 >/dev/null 2>&1; then
        fail "Python 3 is needed. Install it with your package manager (for example: sudo apt install python3)."
        exit 1
    fi
}

install_runtime() {
    mkdir -p "$RUNTIME_DIR"
    local name
    for name in "${RUNTIME_FILES[@]}"; do
        cp "$SCRIPTS_DIR/$name" "$RUNTIME_DIR/$name"
    done
    chmod +x "$RUNTIME_DIR/open-vault.sh" "$RUNTIME_DIR/vault.py" "$RUNTIME_DIR/thunar.py"
    {
        printf 'OBSIDIAN_KIND=%q\n' "$OBSIDIAN_KIND"
        printf 'OBSIDIAN_CMD=%q\n' "$OBSIDIAN_CMD"
        printf 'OBSIDIAN_ICON=%q\n' "$OBSIDIAN_ICON"
    } >"$RUNTIME_DIR/settings.env"
}

install_menus() {
    local manager installed=0
    for manager in "${FILE_MANAGERS[@]}"; do
        if "detect_$manager"; then
            "add_$manager"
            done_ok "Added to $(file_manager_label "$manager")"
            installed=$((installed + 1))
        fi
    done
    if [ "$installed" -eq 0 ]; then
        note "No supported file manager was found, so entries were added for all of them."
        for manager in "${FILE_MANAGERS[@]}"; do "add_$manager"; done
    fi
    if command -v thunar >/dev/null 2>&1; then
        thunar -q >/dev/null 2>&1 || true
    fi
}

print_how_to_use() {
    printf '\n   %sAll done! How to use it:%s\n' "$C_GREEN" "$C_RESET"
    printf '     1. Right-click any folder.\n'
    printf '     2. Choose "Open as Obsidian Vault".\n'
    printf '        In Files (Nautilus) and Caja it is inside the "Scripts" submenu.\n\n'
    note "If the entry does not show up, close all file manager windows and open them again."
    note "To remove it later, run Uninstall.sh."
}

main() {
    print_banner "Installer"
    check_requirements

    step "Looking for Obsidian..."
    if ! detect_obsidian && ! ask_for_obsidian; then
        fail "Obsidian could not be found. Install it from https://obsidian.md, open it once, then run this installer again."
        exit 1
    fi
    done_ok "Found Obsidian ($OBSIDIAN_KIND): $OBSIDIAN_CMD"

    step "Copying helper files..."
    install_runtime
    done_ok "Helper files are in $RUNTIME_DIR"

    step "Adding the right-click menu entries..."
    install_menus

    print_how_to_use
}

main "$@"
