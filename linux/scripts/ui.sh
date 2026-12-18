#!/usr/bin/env bash
# Open as Vault for Obsidian: friendly, colored terminal output.
# Source this file; it only defines functions.

if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
    C_RESET=$'\033[0m'
    C_PURPLE=$'\033[35m'
    C_BOLD=$'\033[1m'
    C_CYAN=$'\033[36m'
    C_GREEN=$'\033[32m'
    C_YELLOW=$'\033[33m'
    C_RED=$'\033[31m'
else
    C_RESET="" C_PURPLE="" C_BOLD="" C_CYAN="" C_GREEN="" C_YELLOW="" C_RED=""
fi

oav_version() {
    local dir file
    dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    for file in "$dir/../VERSION" "$dir/../../VERSION"; do
        if [ -f "$file" ]; then
            tr -d '[:space:]' <"$file"
            return
        fi
    done
    printf 'dev'
}

print_banner() {
    local subtitle="$1"
    printf '\n'
    printf '%s   +--------------------------------------------+%s\n' "$C_PURPLE" "$C_RESET"
    printf '%s   |%s       %sOpen as Vault for Obsidian%s           %s|%s\n' \
        "$C_PURPLE" "$C_RESET" "$C_BOLD$C_PURPLE" "$C_RESET" "$C_PURPLE" "$C_RESET"
    printf '%s   |       %-37s|%s\n' "$C_PURPLE" "v$(oav_version)  -  $subtitle" "$C_RESET"
    printf '%s   +--------------------------------------------+%s\n\n' "$C_PURPLE" "$C_RESET"
}

step() { printf '   %s>%s %s\n' "$C_CYAN" "$C_RESET" "$*"; }
done_ok() { printf '   %s[OK]%s %s\n' "$C_GREEN" "$C_RESET" "$*"; }
note() { printf '   %s[i]%s %s\n' "$C_YELLOW" "$C_RESET" "$*"; }
fail() { printf '\n   %s[X] %s%s\n' "$C_RED" "$*" "$C_RESET" >&2; }
