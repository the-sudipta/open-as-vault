#!/usr/bin/env bash
# Builds one ready-to-use zip per system in dist/, plus SHA256SUMS.txt.
# Usage: bash tools/build-release.sh

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="$(tr -d '[:space:]' <"$REPO/VERSION")"
DIST="$REPO/dist"

quick_start() {
    case "$1" in
        windows) printf 'Open as Vault for Obsidian %s (Windows)\r\n\r\nInstall:   double-click Install.bat\r\nRemove:    double-click Uninstall.bat\r\nUse it:    right-click any folder > Open as Obsidian Vault\r\n           (Windows 11: click "Show more options" first)\r\n\r\nIf Windows says "Windows protected your PC", click More info > Run anyway.\r\n\r\nHelp: https://github.com/the-sudipta/open-as-vault\r\n' "$VERSION" ;;
        macos) printf 'Open as Vault for Obsidian %s (macOS)\n\nInstall:   double-click Install.command\nRemove:    double-click Uninstall.command\nUse it:    right-click any folder in Finder > Quick Actions > Open as Obsidian Vault\n\nIf macOS blocks the file, right-click it and choose Open.\nOn macOS 15+: System Settings > Privacy & Security > Open Anyway.\n\nHelp: https://github.com/the-sudipta/open-as-vault\n' "$VERSION" ;;
        linux) printf 'Open as Vault for Obsidian %s (Linux)\n\nInstall:   double-click Install.sh and choose Run (or run: bash Install.sh)\nRemove:    double-click Uninstall.sh (or run: bash Uninstall.sh)\nUse it:    right-click any folder > Open as Obsidian Vault\n           (Files and Caja: inside the Scripts submenu)\n\nHelp: https://github.com/the-sudipta/open-as-vault\n' "$VERSION" ;;
    esac
}

build_one() {
    local system="$1" label="$2"
    local name="Open-as-Vault-$label"
    local stage="$DIST/stage/$name"

    mkdir -p "$stage"
    cp -R "$REPO/$system/." "$stage/"
    cp "$REPO/VERSION" "$REPO/LICENSE" "$stage/"
    quick_start "$system" >"$stage/READ ME FIRST.txt"
    find "$stage" -name __pycache__ -prune -exec rm -rf {} +
    find "$stage" -name '*.sh' -o -name '*.command' -o -name '*.py' | while IFS= read -r file; do chmod 755 "$file"; done

    (cd "$DIST/stage" && zip -qrX "$DIST/open-as-vault-$VERSION-$system.zip" "$name")
    printf '  built dist/open-as-vault-%s-%s.zip\n' "$VERSION" "$system"
}

main() {
    rm -rf "$DIST"
    mkdir -p "$DIST/stage"
    build_one windows Windows
    build_one macos macOS
    build_one linux Linux
    rm -rf "$DIST/stage"
    (cd "$DIST" && sha256sum ./*.zip | sed 's| \./| |' >SHA256SUMS.txt)
    printf '  built dist/SHA256SUMS.txt\n'
}

main "$@"
