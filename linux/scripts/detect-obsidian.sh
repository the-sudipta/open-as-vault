#!/usr/bin/env bash
# Open as Vault for Obsidian: finds how Obsidian is installed on Linux.
# Source this file, then call detect_obsidian. It sets:
#   OBSIDIAN_KIND  flatpak | snap | native | appimage
#   OBSIDIAN_CMD   command or AppImage path used to start Obsidian
#   OBSIDIAN_ICON  icon name for the menu entry
# shellcheck disable=SC2034  # variables are read by the scripts that source this file

find_appimage() {
    local folder file
    for folder in "$HOME/Applications" "$HOME/.local/bin" "$HOME/bin" "$HOME/Downloads" "/opt"; do
        [ -d "$folder" ] || continue
        for file in "$folder"/Obsidian*.AppImage "$folder"/obsidian*.AppImage; do
            if [ -f "$file" ]; then
                printf '%s\n' "$file"
                return 0
            fi
        done
    done
    return 1
}

detect_obsidian() {
    OBSIDIAN_KIND=""
    OBSIDIAN_CMD=""
    OBSIDIAN_ICON="obsidian"

    if command -v flatpak >/dev/null 2>&1 && flatpak info md.obsidian.Obsidian >/dev/null 2>&1; then
        OBSIDIAN_KIND="flatpak"
        OBSIDIAN_CMD="flatpak run md.obsidian.Obsidian"
        OBSIDIAN_ICON="md.obsidian.Obsidian"
        return 0
    fi
    if command -v snap >/dev/null 2>&1 && snap list obsidian >/dev/null 2>&1; then
        OBSIDIAN_KIND="snap"
        OBSIDIAN_CMD="snap run obsidian"
        return 0
    fi
    if command -v obsidian >/dev/null 2>&1; then
        OBSIDIAN_KIND="native"
        OBSIDIAN_CMD="$(command -v obsidian)"
        return 0
    fi
    local appimage
    if appimage="$(find_appimage)"; then
        OBSIDIAN_KIND="appimage"
        OBSIDIAN_CMD="$appimage"
        return 0
    fi
    return 1
}
