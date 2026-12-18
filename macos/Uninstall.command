#!/bin/bash
# Open as Vault for Obsidian: Uninstall for macOS. Double-click this file.

cd "$(dirname "$0")" || exit 1
/bin/bash ./scripts/uninstall.sh "$@"
code=$?

if [ -z "${OAV_NO_PAUSE:-}" ]; then
    printf '\n'
    read -r -n 1 -s -p "   Press any key to close this window..."
    printf '\n'
fi
exit "$code"
