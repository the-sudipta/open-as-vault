#!/bin/bash
# shellcheck source-path=SCRIPTDIR
# Open as Vault for Obsidian: macOS installer.
#
#   1. Checks that Obsidian is installed.
#   2. Copies the helper files to ~/Library/Application Support/OpenAsVault.
#   3. Adds the "Open as Obsidian Vault" Quick Action to Finder.
#
# Nothing is installed system-wide and no password is needed.

set -euo pipefail

SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RUNTIME_DIR="$HOME/Library/Application Support/OpenAsVault"
SERVICES_DIR="$HOME/Library/Services"
WORKFLOW_NAME="Open as Obsidian Vault.workflow"

# shellcheck source=./ui.sh
. "$SCRIPTS_DIR/ui.sh"

find_obsidian_app() {
    local app
    for app in "/Applications/Obsidian.app" "$HOME/Applications/Obsidian.app"; do
        if [ -d "$app" ]; then
            printf '%s\n' "$app"
            return 0
        fi
    done
    app="$(mdfind "kMDItemCFBundleIdentifier == 'md.obsidian'" 2>/dev/null | head -n 1 || true)"
    if [ -n "$app" ]; then
        printf '%s\n' "$app"
        return 0
    fi
    return 1
}

install_runtime() {
    mkdir -p "$RUNTIME_DIR"
    cp "$SCRIPTS_DIR/open-vault.sh" "$SCRIPTS_DIR/vault.js" "$RUNTIME_DIR/"
    chmod +x "$RUNTIME_DIR/open-vault.sh"
}

install_quick_action() {
    mkdir -p "$SERVICES_DIR"
    rm -rf "${SERVICES_DIR:?}/$WORKFLOW_NAME"
    cp -R "$SCRIPTS_DIR/$WORKFLOW_NAME" "$SERVICES_DIR/"
    # Files from a downloaded zip are marked as "from the internet".
    # Removing that mark lets macOS run them without extra warnings.
    xattr -dr com.apple.quarantine "$RUNTIME_DIR" "$SERVICES_DIR/$WORKFLOW_NAME" 2>/dev/null || true
    /System/Library/CoreServices/pbs -flush >/dev/null 2>&1 || true
    /System/Library/CoreServices/pbs -update >/dev/null 2>&1 || true
}

print_how_to_use() {
    printf '\n   %sAll done! How to use it:%s\n' "$C_GREEN" "$C_RESET"
    printf '     1. In Finder, right-click any folder.\n'
    printf '     2. Choose Quick Actions > "Open as Obsidian Vault".\n'
    printf '        (It is also in Finder > Services.)\n\n'
    note "If it does not show up, open System Settings > Keyboard > Keyboard Shortcuts >"
    note "Services > Files and Folders, and tick \"Open as Obsidian Vault\"."
    note "The first time a new vault is added, macOS may ask to let Finder run it. Click OK."
    note "To remove it later, double-click Uninstall.command."
}

main() {
    print_banner "Installer"

    if [ "$(uname -s)" != "Darwin" ]; then
        fail "This installer is for macOS."
        exit 1
    fi

    step "Looking for Obsidian..."
    local app
    if ! app="$(find_obsidian_app)"; then
        fail "Obsidian could not be found. Install it from https://obsidian.md, open it once, then run this installer again."
        exit 1
    fi
    done_ok "Found Obsidian: $app"

    step "Copying helper files..."
    install_runtime
    done_ok "Helper files are in $RUNTIME_DIR"

    step "Adding the Finder Quick Action..."
    install_quick_action
    done_ok "\"Open as Obsidian Vault\" is now in Finder's right-click menu."

    print_how_to_use
}

main "$@"
