#!/usr/bin/env bash
# End-to-end test for the Linux installer, menu entries and vault opener.
# Uses a throw-away HOME and a fake "obsidian" program, so nothing real is touched.

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if pgrep -x -i obsidian >/dev/null 2>&1; then
    echo "Obsidian is running. Close it first: this test would restart it." >&2
    exit 1
fi
SANDBOX="$(mktemp -d)"
trap 'pkill -f "$SANDBOX/proc-name/obsidian" 2>/dev/null || true; rm -rf "$SANDBOX"' EXIT

export HOME="$SANDBOX/home"
unset XDG_CONFIG_HOME XDG_DATA_HOME
export OAV_NO_PAUSE=1 OAV_IN_TERMINAL=1 NO_COLOR=1 OPEN_AS_VAULT_QUIET=1
mkdir -p "$HOME" "$SANDBOX/bin"

CALLS="$SANDBOX/obsidian-calls.txt"
CONFIG="$HOME/.config/obsidian/obsidian.json"

# Fake Obsidian: records the link it was asked to open.
cat >"$SANDBOX/bin/obsidian" <<EOF
#!/usr/bin/env bash
printf '%s\n' "\$*" >>"$CALLS"
EOF
# Fake file managers, so the installer adds every menu entry.
for manager in nautilus nemo dolphin thunar caja; do
    printf '#!/bin/sh\nexit 0\n' >"$SANDBOX/bin/$manager"
done
chmod +x "$SANDBOX/bin/"*
export PATH="$SANDBOX/bin:$PATH"

pass() { printf '  PASS  %s\n' "$*"; }
die() { printf '  FAIL  %s\n' "$*" >&2; exit 1; }
wait_for_calls() {
    local expected="$1" tries=0
    while [ "$( { cat "$CALLS" 2>/dev/null || true; } | wc -l)" -lt "$expected" ] && [ "$tries" -lt 50 ]; do
        sleep 0.1
        tries=$((tries + 1))
    done
}
vault_id_for() {
    python3 -c 'import json,sys; c=json.load(open(sys.argv[1])); print(next(k for k,v in c["vaults"].items() if v["path"]==sys.argv[2]))' "$CONFIG" "$1"
}

echo "Linux end-to-end test"

# 1. Install
bash "$REPO/linux/Install.sh" >/dev/null
RUNTIME="$HOME/.local/share/open-as-vault"
[ -x "$RUNTIME/open-vault.sh" ] || die "runtime not installed"
grep -q "OBSIDIAN_KIND=native" "$RUNTIME/settings.env" || die "Obsidian not detected"
[ -x "$HOME/.local/share/nautilus/scripts/Open as Obsidian Vault" ] || die "Nautilus script missing"
[ -x "$HOME/.config/caja/scripts/Open as Obsidian Vault" ] || die "Caja script missing"
[ -f "$HOME/.local/share/nemo/actions/open-as-obsidian-vault.nemo_action" ] || die "Nemo action missing"
[ -x "$HOME/.local/share/kio/servicemenus/open-as-obsidian-vault.desktop" ] || die "Dolphin menu missing"
grep -q "open-as-obsidian-vault" "$HOME/.config/Thunar/uca.xml" || die "Thunar action missing"
pass "installer added runtime and 5 file manager entries"

# 2. Existing settings in obsidian.json are kept, a new folder is registered
mkdir -p "$(dirname "$CONFIG")" "$SANDBOX/My Notes ঘর" "$SANDBOX/Second"
printf '{"vaults":{"aaaaaaaaaaaaaaaa":{"path":"%s","ts":1,"open":true}},"updateDisabled":true}' \
    "$SANDBOX/Second" >"$CONFIG"
"$RUNTIME/open-vault.sh" "$SANDBOX/My Notes ঘর/"
wait_for_calls 1
NEW_ID="$(vault_id_for "$SANDBOX/My Notes ঘর")"
[[ "$NEW_ID" =~ ^[0-9a-f]{16}$ ]] || die "bad vault id: $NEW_ID"
grep -q '"updateDisabled":true' "$CONFIG" || die "other settings were lost"
[ -f "$CONFIG.bak" ] || die "no backup written"
grep -qx "obsidian://open?vault=$NEW_ID" "$CALLS" || die "Obsidian not launched with the new id"
pass "new folder registered (unicode + spaces), settings kept, backup made"

# 3. A known vault opens without touching the file
before="$(cat "$CONFIG")"
"$RUNTIME/open-vault.sh" "$SANDBOX/Second"
wait_for_calls 2
[ "$(cat "$CONFIG")" = "$before" ] || die "config changed for a known vault"
grep -qx "obsidian://open?vault=aaaaaaaaaaaaaaaa" "$CALLS" || die "known vault not opened by id"
pass "known vault opened by id, file untouched"

# 4. Nautilus wrapper: right-click on the empty space inside a folder
mkdir -p "$SANDBOX/Background"
(cd "$SANDBOX" && NAUTILUS_SCRIPT_CURRENT_URI="file://$SANDBOX/Background" \
    "$HOME/.local/share/nautilus/scripts/Open as Obsidian Vault")
wait_for_calls 3
vault_id_for "$SANDBOX/Background" >/dev/null || die "background folder not registered"
pass "Nautilus 'inside folder' click works through the file:// link"

# 5. Obsidian running: it is stopped, the vault is added, open vaults are kept open
# A small script named "obsidian" stands in for the app. (A renamed copy of
# sleep does not work: some systems ship a sleep that refuses a new name.)
mkdir -p "$SANDBOX/proc-name"
cat >"$SANDBOX/proc-name/obsidian" <<'EOF'
#!/bin/sh
sleep "$1" &
trap 'kill $! 2>/dev/null; exit 0' TERM INT
wait
EOF
chmod +x "$SANDBOX/proc-name/obsidian"
"$SANDBOX/proc-name/obsidian" 300 &
sleep 0.3
pgrep -x obsidian >/dev/null || die "could not start the fake running Obsidian"
mkdir -p "$SANDBOX/While Running"
"$RUNTIME/open-vault.sh" "$SANDBOX/While Running"
wait_for_calls 4
pgrep -x obsidian >/dev/null && die "running Obsidian was not stopped"
vault_id_for "$SANDBOX/While Running" >/dev/null || die "vault not added while running"
python3 -c 'import json,sys; c=json.load(open(sys.argv[1])); assert c["vaults"]["aaaaaaaaaaaaaaaa"]["open"] is True' "$CONFIG" ||
    die "previously open vault lost its open flag"
pass "running Obsidian restarted, open vaults kept"

# 6. Missing folder fails cleanly
if "$RUNTIME/open-vault.sh" "$SANDBOX/does-not-exist" 2>/dev/null; then die "missing folder accepted"; fi
pass "missing folder is rejected"

# 7. Uninstall removes everything except Obsidian's own files
bash "$REPO/linux/Uninstall.sh" >/dev/null
[ ! -e "$RUNTIME" ] || die "runtime left behind"
[ ! -e "$HOME/.local/share/nautilus/scripts/Open as Obsidian Vault" ] || die "Nautilus script left"
[ ! -e "$HOME/.local/share/nemo/actions/open-as-obsidian-vault.nemo_action" ] || die "Nemo action left"
[ ! -e "$HOME/.local/share/kio/servicemenus/open-as-obsidian-vault.desktop" ] || die "Dolphin menu left"
grep -q "open-as-obsidian-vault" "$HOME/.config/Thunar/uca.xml" && die "Thunar action left"
[ -f "$CONFIG" ] || die "uninstall touched obsidian.json"
pass "uninstaller removed every entry and kept the vault list"

echo "All Linux end-to-end checks passed."
