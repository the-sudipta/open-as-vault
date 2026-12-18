#!/usr/bin/env bash
# Open as Vault for Obsidian: Uninstall for Linux.
# Double-click and choose "Run" (or "Run as a Program"), or run:  bash Uninstall.sh

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Started from a file manager with no terminal: reopen in a terminal window
# so you can see what is happening.
if [ ! -t 1 ] && [ -z "${OAV_IN_TERMINAL:-}" ]; then
    export OAV_IN_TERMINAL=1
    self="$HERE/Uninstall.sh"
    for term in x-terminal-emulator gnome-terminal kgx ptyxis konsole xfce4-terminal mate-terminal xterm; do
        command -v "$term" >/dev/null 2>&1 || continue
        case "$term" in
            gnome-terminal | kgx | ptyxis) exec "$term" -- bash "$self" "$@" ;;
            xfce4-terminal | mate-terminal) exec "$term" -x bash "$self" "$@" ;;
            *) exec "$term" -e bash "$self" "$@" ;;
        esac
    done
fi

bash "$HERE/scripts/uninstall.sh" "$@"
code=$?

if [ -t 0 ] && [ -z "${OAV_NO_PAUSE:-}" ]; then
    printf '\n'
    read -r -p "   Press Enter to close this window..." _
fi
exit "$code"
