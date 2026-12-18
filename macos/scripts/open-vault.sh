#!/bin/bash
# Open as Vault for Obsidian (macOS)
# Opens a folder as an Obsidian vault. Called by the Finder Quick Action.
#
#   Known vault: Obsidian opens it straight away.
#   New folder:  it is added to Obsidian's vault list, then opened. If Obsidian
#                is running it is restarted first, because Obsidian only reads
#                its vault list at start-up.
#
# Set OPEN_AS_VAULT_QUIET=1 to show no dialogs (questions are answered "yes").

set -euo pipefail

APP_TITLE="Open as Vault"
RUNTIME_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_FILE="$RUNTIME_DIR/open-as-vault.log"
VAULT_TOOL="$RUNTIME_DIR/vault.js"
CONFIG_FILE="$HOME/Library/Application Support/obsidian/obsidian.json"
STOP_TIMEOUT_SECONDS=20

log() {
    printf '%s  %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >>"$LOG_FILE" 2>/dev/null || true
}

# Text is passed as an argument, so quotes in folder names cannot break the script.
show_error() {
    log "ERROR  $1"
    if [ "${OPEN_AS_VAULT_QUIET:-0}" = "1" ]; then
        printf '%s\n' "$1" >&2
        return
    fi
    osascript - "$1" "$APP_TITLE" >/dev/null 2>&1 <<'EOF' || printf '%s\n' "$1" >&2
on run argv
    display alert (item 2 of argv) message (item 1 of argv) as critical
end run
EOF
}

confirm() {
    if [ "${OPEN_AS_VAULT_QUIET:-0}" = "1" ]; then return 0; fi
    local answer
    answer="$(osascript - "$1" "$APP_TITLE" "$2" 2>/dev/null <<'EOF'
on run argv
    try
        set reply to display dialog (item 1 of argv) with title (item 2 of argv) ¬
            buttons {"Cancel", item 3 of argv} default button 2 with icon caution
        return button returned of reply
    on error
        return "Cancel"
    end try
end run
EOF
)" || true
    [ "$answer" = "$2" ]
}

vault_tool() {
    osascript -l JavaScript "$VAULT_TOOL" "$@" 2>>"$LOG_FILE"
}

is_obsidian_running() {
    pgrep -x Obsidian >/dev/null 2>&1
}

stop_obsidian() {
    pkill -TERM -x Obsidian >/dev/null 2>&1 || true
    local waited=0
    while is_obsidian_running && [ "$waited" -lt $((STOP_TIMEOUT_SECONDS * 2)) ]; do
        sleep 0.5
        waited=$((waited + 1))
    done
    if is_obsidian_running; then
        pkill -KILL -x Obsidian >/dev/null 2>&1 || true
        sleep 1
    fi
}

launch_vault() {
    open "obsidian://open?vault=$1"
}

main() {
    if [ $# -lt 1 ] || [ -z "$1" ]; then
        show_error "No folder was given."
        exit 1
    fi

    local folder
    if ! folder="$(cd -- "$1" 2>/dev/null && pwd -P)" || [ -z "$folder" ]; then
        show_error "This folder could not be found: $1"
        exit 1
    fi
    if [ "$folder" = "/" ]; then
        confirm "You are about to open the whole disk as a vault. Obsidian will scan every file, which can be very slow." "Continue" || exit 0
    fi

    local vault_id
    if ! vault_id="$(vault_tool find "$CONFIG_FILE" "$folder")"; then
        show_error "Obsidian's vault list could not be read: $CONFIG_FILE"
        exit 1
    fi

    if [ -n "$vault_id" ]; then
        log "Opening known vault $vault_id  $folder"
        launch_vault "$vault_id"
        return
    fi

    local reopen=()
    if is_obsidian_running; then
        confirm "Obsidian needs a quick restart to add this new vault:

$folder

Your notes are saved automatically." "Restart Obsidian" || exit 0
        while IFS= read -r line; do
            [ -n "$line" ] && reopen+=("$line")
        done < <(vault_tool open-ids "$CONFIG_FILE")
        stop_obsidian
    fi

    if ! vault_id="$(vault_tool add "$CONFIG_FILE" "$folder" ${reopen[@]+"${reopen[@]}"})" ||
        [ -z "$vault_id" ]; then
        show_error "The folder could not be added to Obsidian's vault list: $CONFIG_FILE"
        exit 1
    fi
    log "Added new vault $vault_id  $folder"
    launch_vault "$vault_id"
}

# Finder can pass several folders at once: open each one.
if [ $# -eq 0 ]; then
    main ""
fi
for target in "$@"; do
    main "$target"
done
