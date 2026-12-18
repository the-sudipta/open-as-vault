#!/bin/bash
# shellcheck source-path=SCRIPTDIR
# Open as Vault for Obsidian: macOS uninstaller.
# Removes the Finder Quick Action and the helper files. Your vaults, your notes
# and Obsidian's own settings are never touched.

set -euo pipefail

SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RUNTIME_DIR="$HOME/Library/Application Support/OpenAsVault"
WORKFLOW="$HOME/Library/Services/Open as Obsidian Vault.workflow"

# shellcheck source=./ui.sh
. "$SCRIPTS_DIR/ui.sh"

main() {
    print_banner "Uninstaller"

    step "Removing the Finder Quick Action..."
    if [ -d "$WORKFLOW" ]; then
        rm -rf "$WORKFLOW"
        /System/Library/CoreServices/pbs -flush >/dev/null 2>&1 || true
        /System/Library/CoreServices/pbs -update >/dev/null 2>&1 || true
        done_ok "Quick Action removed."
    else
        note "The Quick Action was not installed."
    fi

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
