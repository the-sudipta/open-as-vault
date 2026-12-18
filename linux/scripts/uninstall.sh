#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
# Open as Vault for Obsidian: Linux uninstaller.
# Removes every menu entry and the helper files. Your vaults, your notes and
# Obsidian's own settings are never touched.

set -euo pipefail

SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RUNTIME_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/open-as-vault"

# shellcheck source=./ui.sh
. "$SCRIPTS_DIR/ui.sh"
# shellcheck source=./file-managers.sh
. "$SCRIPTS_DIR/file-managers.sh"

main() {
    print_banner "Uninstaller"

    step "Removing the right-click menu entries..."
    local manager
    for manager in "${FILE_MANAGERS[@]}"; do
        "remove_$manager"
    done
    if command -v thunar >/dev/null 2>&1; then
        thunar -q >/dev/null 2>&1 || true
    fi
    done_ok "Menu entries removed."

    step "Removing helper files..."
    if [ -d "$RUNTIME_DIR" ]; then
        rm -rf "$RUNTIME_DIR"
        done_ok "Deleted $RUNTIME_DIR"
    else
        note "No helper files were found."
    fi

    printf '\n   %sOpen as Vault has been removed. Your vaults and notes are untouched.%s\n' \
        "$C_GREEN" "$C_RESET"
}

main "$@"
