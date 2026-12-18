#!/usr/bin/env bash
# macOS end-to-end test: installer, Quick Action command, vault logic, uninstaller.
# On a Mac it uses the real osascript (JavaScript), so vault.js runs for real.
# On Linux, osascript, uname, mdfind and xattr are replaced by small stand-ins.
# "open" is always a stand-in, so no real app is launched.

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if pgrep -x Obsidian >/dev/null 2>&1; then
    echo "Obsidian is running. Close it first: this test would restart it." >&2
    exit 1
fi
# Resolve links (on a Mac /var is a link to /private/var), because the
# Quick Action stores the real path of a folder.
SANDBOX="$(cd "$(mktemp -d)" && pwd -P)"
trap 'pkill -f "$SANDBOX/proc" 2>/dev/null || true; rm -rf "$SANDBOX"' EXIT

export HOME="$SANDBOX/home" OAV_NO_PAUSE=1 NO_COLOR=1 OPEN_AS_VAULT_QUIET=1
mkdir -p "$HOME/Applications/Obsidian.app" "$SANDBOX/bin"
CALLS="$SANDBOX/open-calls.txt"
CONFIG="$HOME/Library/Application Support/obsidian/obsidian.json"

printf '#!/bin/sh\nprintf "%%s\\n" "$*" >>"%s"\n' "$CALLS" >"$SANDBOX/bin/open"
HOST_OS="$(uname -s)"
if [ "$HOST_OS" != "Darwin" ]; then
    cp "$REPO/tests/support/osascript" "$REPO/tests/support/jxa-shim.js" "$SANDBOX/bin/"
    printf '#!/bin/sh\necho Darwin\n' >"$SANDBOX/bin/uname"
    printf '#!/bin/sh\nexit 0\n' >"$SANDBOX/bin/mdfind"
    printf '#!/bin/sh\nexit 0\n' >"$SANDBOX/bin/xattr"
fi
chmod +x "$SANDBOX/bin/"*
export PATH="$SANDBOX/bin:$PATH"

pass() { printf '  PASS  %s\n' "$*"; }
die() { printf '  FAIL  %s\n' "$*" >&2; exit 1; }
vault_id_for() {
    python3 -c 'import json,sys; c=json.load(open(sys.argv[1])); print(next(k for k,v in c["vaults"].items() if v["path"]==sys.argv[2]))' "$CONFIG" "$1"
}

echo "macOS end-to-end test ($HOST_OS)"

bash "$REPO/macos/Install.command" >/dev/null
RUNTIME="$HOME/Library/Application Support/OpenAsVault"
WORKFLOW="$HOME/Library/Services/Open as Obsidian Vault.workflow"
[ -x "$RUNTIME/open-vault.sh" ] && [ -f "$RUNTIME/vault.js" ] || die "runtime not installed"
[ -f "$WORKFLOW/Contents/document.wflow" ] || die "Quick Action not installed"
pass "installer copied runtime and Quick Action"

# The exact command stored in the Quick Action, run the way Automator runs it.
COMMAND="$(python3 -c 'import plistlib,sys; d=plistlib.load(open(sys.argv[1],"rb")); print(d["actions"][0]["action"]["ActionParameters"]["COMMAND_STRING"])' "$WORKFLOW/Contents/document.wflow")"
mkdir -p "$SANDBOX/Notes ঘর" "$SANDBOX/Known" "$(dirname "$CONFIG")"
printf '{"vaults":{"bbbbbbbbbbbbbbbb":{"path":"%s","ts":1,"open":true}},"frame":"hidden"}' "$SANDBOX/Known" >"$CONFIG"

/bin/bash -c "$COMMAND" quick-action "$SANDBOX/Notes ঘর"
NEW_ID="$(vault_id_for "$SANDBOX/Notes ঘর")"
grep -qx "obsidian://open?vault=$NEW_ID" "$CALLS" || die "new vault not opened"
grep -q '"frame":"hidden"' "$CONFIG" || die "settings lost"
pass "Quick Action command registered and opened a new folder"

/bin/bash -c "$COMMAND" quick-action "$SANDBOX/Known/"
grep -qx "obsidian://open?vault=bbbbbbbbbbbbbbbb" "$CALLS" || die "known vault not opened"
pass "known vault opened by id"

mkdir -p "$SANDBOX/proc" "$SANDBOX/Later"
if [ "$HOST_OS" = "Darwin" ]; then
    cp "$(command -v sleep)" "$SANDBOX/proc/Obsidian"
else
    # Some Linux systems ship a sleep that refuses to run under a new name,
    # so a small script named "Obsidian" stands in for the app there.
    cat >"$SANDBOX/proc/Obsidian" <<'EOF'
#!/bin/sh
sleep "$1" &
trap 'kill $! 2>/dev/null; exit 0' TERM INT
wait
EOF
    chmod +x "$SANDBOX/proc/Obsidian"
fi
"$SANDBOX/proc/Obsidian" 300 &
sleep 0.3
/bin/bash -c "$COMMAND" quick-action "$SANDBOX/Later"
pgrep -x Obsidian >/dev/null && die "running Obsidian was not stopped"
vault_id_for "$SANDBOX/Later" >/dev/null || die "vault not added while Obsidian was running"
pass "running Obsidian restarted before the vault list changed"

bash "$REPO/macos/Uninstall.command" >/dev/null
[ ! -e "$RUNTIME" ] && [ ! -e "$WORKFLOW" ] || die "uninstall left files behind"
[ -f "$CONFIG" ] || die "uninstall touched obsidian.json"
pass "uninstaller removed everything and kept the vault list"

echo "All macOS end-to-end checks passed."
