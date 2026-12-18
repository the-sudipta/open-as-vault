#!/usr/bin/env bash
# Open as Vault for Obsidian: right-click menu entries for Linux file managers.
# Source this file. Each file manager has one add_* and one remove_* function.
# Callers must set RUNTIME_DIR (where open-vault.sh lives) and OBSIDIAN_ICON.
# shellcheck disable=SC2034  # variables are read by the scripts that source this file

MENU_NAME="Open as Obsidian Vault"
MENU_ID="open-as-obsidian-vault"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"

FM_SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

has_command() { command -v "$1" >/dev/null 2>&1; }

launcher() { printf '%s/open-vault.sh' "$RUNTIME_DIR"; }

# Writes a small wrapper used by Nautilus and Caja "Scripts" menus.
# They pass the selected folders as arguments, or nothing when you
# right-click the empty space inside a folder.
write_script_wrapper() {
    local target="$1" uri_variable="$2"
    mkdir -p "$(dirname "$target")"
    cat >"$target" <<EOF
#!/usr/bin/env bash
# $MENU_NAME (installed by Open as Vault for Obsidian)
if [ \$# -eq 0 ]; then
    set -- "\${$uri_variable:-\$PWD}"
fi
exec "$(launcher)" "\$1"
EOF
    chmod +x "$target"
}

# --- Nautilus (GNOME Files) ------------------------------------------------
nautilus_target() { printf '%s/nautilus/scripts/%s' "$DATA_HOME" "$MENU_NAME"; }
detect_nautilus() { has_command nautilus; }
add_nautilus() { write_script_wrapper "$(nautilus_target)" NAUTILUS_SCRIPT_CURRENT_URI; }
remove_nautilus() { rm -f "$(nautilus_target)"; }

# --- Caja (MATE) -------------------------------------------------------------
caja_target() { printf '%s/caja/scripts/%s' "$CONFIG_HOME" "$MENU_NAME"; }
detect_caja() { has_command caja; }
add_caja() { write_script_wrapper "$(caja_target)" CAJA_SCRIPT_CURRENT_URI; }
remove_caja() { rm -f "$(caja_target)"; }

# --- Nemo (Cinnamon) ---------------------------------------------------------
nemo_folder() { printf '%s/nemo/actions' "$DATA_HOME"; }
detect_nemo() { has_command nemo; }
add_nemo() {
    local folder
    folder="$(nemo_folder)"
    mkdir -p "$folder"
    cat >"$folder/$MENU_ID.nemo_action" <<EOF
[Nemo Action]
Name=$MENU_NAME
Comment=Open this folder as an Obsidian vault
Exec="$(launcher)" %F
Icon-Name=$OBSIDIAN_ICON
Selection=s
Extensions=dir;
EOF
    cat >"$folder/$MENU_ID-here.nemo_action" <<EOF
[Nemo Action]
Name=$MENU_NAME
Comment=Open the current folder as an Obsidian vault
Exec="$(launcher)" %P
Icon-Name=$OBSIDIAN_ICON
Selection=none
Extensions=any;
EOF
}
remove_nemo() {
    rm -f "$(nemo_folder)/$MENU_ID.nemo_action" "$(nemo_folder)/$MENU_ID-here.nemo_action"
}

# --- Dolphin (KDE) -----------------------------------------------------------
dolphin_targets() {
    printf '%s\n' "$DATA_HOME/kio/servicemenus/$MENU_ID.desktop" \
        "$DATA_HOME/kservices5/ServiceMenus/$MENU_ID.desktop"
}
detect_dolphin() { has_command dolphin; }
add_dolphin() {
    local target
    while IFS= read -r target; do
        mkdir -p "$(dirname "$target")"
        cat >"$target" <<EOF
[Desktop Entry]
Type=Service
MimeType=inode/directory;
Actions=openAsObsidianVault;
X-KDE-ServiceTypes=KonqPopupMenu/Plugin
X-KDE-Priority=TopLevel

[Desktop Action openAsObsidianVault]
Name=$MENU_NAME
Icon=$OBSIDIAN_ICON
Exec="$(launcher)" %f
EOF
        # Dolphin 5.85 and newer only load service menus that are executable.
        chmod +x "$target"
    done < <(dolphin_targets)
}
remove_dolphin() {
    local target
    while IFS= read -r target; do rm -f "$target"; done < <(dolphin_targets)
}

# --- Thunar (XFCE) -----------------------------------------------------------
thunar_file() { printf '%s/Thunar/uca.xml' "$CONFIG_HOME"; }
detect_thunar() { has_command thunar; }
add_thunar() {
    python3 "$FM_SCRIPTS_DIR/thunar.py" add "$(thunar_file)" "\"$(launcher)\" %f" "$OBSIDIAN_ICON"
}
remove_thunar() {
    if [ -f "$(thunar_file)" ]; then
        python3 "$FM_SCRIPTS_DIR/thunar.py" remove "$(thunar_file)"
    fi
}

# --- All of them -------------------------------------------------------------
FILE_MANAGERS=(nautilus nemo dolphin thunar caja)

file_manager_label() {
    case "$1" in
        nautilus) printf 'Files (Nautilus)' ;;
        nemo) printf 'Nemo' ;;
        dolphin) printf 'Dolphin' ;;
        thunar) printf 'Thunar' ;;
        caja) printf 'Caja' ;;
    esac
}
