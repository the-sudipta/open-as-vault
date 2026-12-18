#!/usr/bin/env bash
# Open as Vault for Obsidian (Linux)
# Opens a folder as an Obsidian vault. Called by the file manager menu entry.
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
SETTINGS_FILE="$RUNTIME_DIR/settings.env"
LOG_FILE="$RUNTIME_DIR/open-as-vault.log"
VAULT_TOOL="$RUNTIME_DIR/vault.py"
STOP_TIMEOUT_SECONDS=20

OBSIDIAN_KIND="native"
OBSIDIAN_CMD="obsidian"

log() {
    printf '%s  %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >>"$LOG_FILE" 2>/dev/null || true
}

show_error() {
    local text="$1"
    log "ERROR  $text"
    if [ "${OPEN_AS_VAULT_QUIET:-0}" = "1" ]; then
        printf '%s\n' "$text" >&2
        return
    fi
    if command -v zenity >/dev/null 2>&1; then
        zenity --error --title="$APP_TITLE" --text="$text" 2>/dev/null && return
    fi
    if command -v kdialog >/dev/null 2>&1; then
        kdialog --title "$APP_TITLE" --error "$text" 2>/dev/null && return
    fi
    if command -v notify-send >/dev/null 2>&1; then
        notify-send "$APP_TITLE" "$text" 2>/dev/null && return
    fi
    printf '%s\n' "$text" >&2
}

confirm() {
    local text="$1"
    if [ "${OPEN_AS_VAULT_QUIET:-0}" = "1" ]; then return 0; fi
    if command -v zenity >/dev/null 2>&1; then
        zenity --question --title="$APP_TITLE" --text="$text" 2>/dev/null
        return
    fi
    if command -v kdialog >/dev/null 2>&1; then
        kdialog --title "$APP_TITLE" --yesno "$text" 2>/dev/null
        return
    fi
    return 0
}

load_settings() {
    if [ -f "$SETTINGS_FILE" ]; then
        # shellcheck source=/dev/null
        . "$SETTINGS_FILE"
    fi
}

config_file() {
    local base="${XDG_CONFIG_HOME:-$HOME/.config}/obsidian/obsidian.json"
    local flatpak="$HOME/.var/app/md.obsidian.Obsidian/config/obsidian/obsidian.json"
    local snap="$HOME/snap/obsidian/current/.config/obsidian/obsidian.json"
    local candidates
    case "$OBSIDIAN_KIND" in
        flatpak) candidates=("$flatpak" "$base") ;;
        snap) candidates=("$snap" "$base") ;;
        *) candidates=("$base") ;;
    esac
    local file
    for file in "${candidates[@]}"; do
        if [ -f "$file" ]; then
            printf '%s\n' "$file"
            return
        fi
    done
    printf '%s\n' "${candidates[0]}"
}

resolve_folder() {
    local raw="$1"
    case "$raw" in
        file://*) raw="$(python3 -c 'import sys, urllib.parse as u; print(u.unquote(u.urlparse(sys.argv[1]).path))' "$raw")" ;;
    esac
    (cd -- "$raw" 2>/dev/null && pwd -P)
}

is_obsidian_running() {
    pgrep -x -i obsidian >/dev/null 2>&1
}

stop_obsidian() {
    if [ "$OBSIDIAN_KIND" = "flatpak" ] && command -v flatpak >/dev/null 2>&1; then
        flatpak kill md.obsidian.Obsidian >/dev/null 2>&1 || true
    fi
    pkill -TERM -x -i obsidian >/dev/null 2>&1 || true

    local waited=0
    while is_obsidian_running && [ "$waited" -lt $((STOP_TIMEOUT_SECONDS * 2)) ]; do
        sleep 0.5
        waited=$((waited + 1))
    done
    if is_obsidian_running; then
        pkill -KILL -x -i obsidian >/dev/null 2>&1 || true
        sleep 1
    fi
}

run_detached() {
    if command -v setsid >/dev/null 2>&1; then
        setsid "$@" >/dev/null 2>&1 </dev/null &
    else
        nohup "$@" >/dev/null 2>&1 </dev/null &
    fi
}

launch_vault() {
    local uri="obsidian://open?vault=$1"
    case "$OBSIDIAN_KIND" in
        flatpak) run_detached flatpak run md.obsidian.Obsidian "$uri" ;;
        snap) run_detached snap run obsidian "$uri" ;;
        *)
            if [ -n "$OBSIDIAN_CMD" ] && command -v "$OBSIDIAN_CMD" >/dev/null 2>&1; then
                run_detached "$OBSIDIAN_CMD" "$uri"
            else
                run_detached xdg-open "$uri"
            fi
            ;;
    esac
}

main() {
    if [ $# -lt 1 ] || [ -z "$1" ]; then
        show_error "No folder was given."
        exit 1
    fi
    load_settings

    local folder
    if ! folder="$(resolve_folder "$1")" || [ -z "$folder" ]; then
        show_error "This folder could not be found: $1"
        exit 1
    fi
    if [ "$folder" = "/" ]; then
        confirm "You are about to open the whole file system as a vault. Obsidian will scan every file, which can be very slow. Continue?" || exit 0
    fi

    local config vault_id
    config="$(config_file)"
    if ! vault_id="$(python3 "$VAULT_TOOL" find "$config" "$folder" 2>>"$LOG_FILE")"; then
        show_error "Obsidian's vault list could not be read: $config"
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

Your notes are saved automatically. Restart Obsidian now?" || exit 0
        mapfile -t reopen < <(python3 "$VAULT_TOOL" open-ids "$config" 2>>"$LOG_FILE")
        stop_obsidian
    fi

    if ! vault_id="$(python3 "$VAULT_TOOL" add "$config" "$folder" --reopen ${reopen[@]+"${reopen[@]}"} 2>>"$LOG_FILE")" ||
        [ -z "$vault_id" ]; then
        show_error "The folder could not be added to Obsidian's vault list: $config"
        exit 1
    fi
    log "Added new vault $vault_id  $folder"
    launch_vault "$vault_id"
}

main "$@"
