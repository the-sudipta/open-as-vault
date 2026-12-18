<div align="center">

<img src="assets/social-preview.png" alt="Open as Vault for Obsidian: right-click any folder and open it as a vault" width="100%">

# Open as Vault for Obsidian

**Right-click any folder. Open it as an Obsidian vault.**
One double-click to install. One double-click to remove. Windows, macOS and Linux.

[![Latest release](https://img.shields.io/github/v/release/the-sudipta/open-as-vault?style=flat-square&color=7C3AED&label=download)](https://github.com/the-sudipta/open-as-vault/releases/latest)
[![Tests](https://img.shields.io/github/actions/workflow/status/the-sudipta/open-as-vault/ci.yml?branch=main&style=flat-square&label=tests)](https://github.com/the-sudipta/open-as-vault/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-7C3AED?style=flat-square)](LICENSE)
![Platforms](https://img.shields.io/badge/platforms-Windows%20%7C%20macOS%20%7C%20Linux-4C1D95?style=flat-square)
![No admin rights](https://img.shields.io/badge/admin%20rights-not%20needed-22C55E?style=flat-square)

</div>

---

## Why this exists

Obsidian can only open a folder as a vault from inside the app:
**Open vault > Open folder as vault > browse > select**. Every time.

Simple "Open in Obsidian" shortcuts found online only work for folders that
Obsidian already knows. Try them on a brand-new folder and Obsidian opens the
wrong vault or the vault picker.

**Open as Vault fixes both problems.** It adds one entry to your right-click menu
that works on *any* folder, new or old, just like "Open with Code" in VS Code.

## Features

- **Works on new folders.** Never-opened folders are added to Obsidian's vault list for you.
- **Works on existing vaults.** Known vaults open instantly, nothing is changed.
- **Right-click inside a folder too.** On Windows you can right-click the empty space in a folder.
- **Finds Obsidian by itself.** Standard installs, custom folders (like `E:\Apps\Obsidian`), Flatpak, Snap and AppImage.
- **Safe with your settings.** Only the vault list is touched, and a backup (`obsidian.json.bak`) is made before every change.
- **No admin rights, no sudo.** Everything is installed for your user account only.
- **Clean uninstall.** One double-click removes every trace. Your vaults and notes are never touched.
- **No dependencies to install.** It uses tools already on your computer.

## Download and install

Go to the **[latest release](https://github.com/the-sudipta/open-as-vault/releases/latest)**, download the zip for your system and extract it.

| System | Install | Remove | Where you will find it |
| --- | --- | --- | --- |
| **Windows 10 / 11** | Double-click `Install.bat` | Double-click `Uninstall.bat` | Right-click a folder. On Windows 11, click **Show more options** first (or press <kbd>Shift</kbd>+<kbd>F10</kbd>). |
| **macOS 11+** | Double-click `Install.command` | Double-click `Uninstall.command` | Right-click a folder in Finder, then **Quick Actions**. |
| **Linux** | Double-click `Install.sh` and choose **Run** | Double-click `Uninstall.sh` | Right-click a folder. In Files (Nautilus) and Caja it is in the **Scripts** submenu. |

> [!TIP]
> Open Obsidian at least once before installing, so it can set itself up.

### First-run security messages

Files downloaded from the internet get an extra check the first time you open them. This is normal for any free tool that is not sold through an app store.

<details>
<summary><b>Windows:</b> "Windows protected your PC"</summary>

Click **More info**, then **Run anyway**. If you see "Open File - Security Warning", click **Run**.
</details>

<details>
<summary><b>macOS:</b> "Install.command cannot be opened"</summary>

Right-click `Install.command`, choose **Open**, then click **Open** again.
On macOS 15 or newer: open **System Settings > Privacy & Security**, scroll down and click **Open Anyway**.
</details>

<details>
<summary><b>Linux:</b> double-click only opens a text editor</summary>

Right-click `Install.sh` and choose **Run as a Program**. Or open a terminal in the folder and run:

```bash
bash Install.sh
```
</details>

## How to use it

1. Right-click any folder.
2. Choose **Open as Obsidian Vault**.
3. That's it. Obsidian opens the folder as a vault.

If the folder is new and Obsidian is already open, you will be asked to restart
Obsidian once. Obsidian only reads its vault list when it starts, so this short
restart is needed to add the new vault. Your notes are saved automatically and
the vaults you had open come back.

## How it works

```mermaid
flowchart LR
    A["Right-click a folder"] --> B{"Is it already a vault?"}
    B -- Yes --> E["Open it with its vault ID"]
    B -- No --> C{"Is Obsidian running?"}
    C -- Yes --> D["Ask, then close Obsidian safely"]
    C -- No --> F["Back up obsidian.json<br/>and add the folder"]
    D --> F
    F --> E
    E --> G["Obsidian opens the vault"]
```

Obsidian keeps its list of vaults in a small file called `obsidian.json`.
Each vault has a random 16-character ID. Obsidian can open any vault in that list
through a link like `obsidian://open?vault=<ID>`. This tool adds the folder to the
list when needed, then opens that link.

### What exactly gets installed

Nothing is hidden. This is the complete list.

| System | Menu entry | Helper files |
| --- | --- | --- |
| Windows | `HKCU\Software\Classes\Directory\shell\OpenAsObsidianVault` and `...\Directory\Background\shell\OpenAsObsidianVault` | `%LOCALAPPDATA%\OpenAsVault\` |
| macOS | `~/Library/Services/Open as Obsidian Vault.workflow` | `~/Library/Application Support/OpenAsVault/` |
| Linux | Nautilus/Caja scripts, Nemo actions, Dolphin service menu, Thunar custom action | `~/.local/share/open-as-vault/` |

The only file of Obsidian's that is changed is `obsidian.json`, and only its `vaults` section.

## Supported setups

| | Supported |
| --- | --- |
| **Windows** | Windows 10 and 11. Standard, per-user and custom-folder installs of Obsidian. |
| **macOS** | macOS 11 Big Sur or newer. Obsidian in `/Applications` or `~/Applications`. |
| **Linux file managers** | Files (Nautilus), Nemo, Dolphin, Thunar, Caja |
| **Linux Obsidian installs** | Flatpak, Snap, `.deb` / `.rpm` / AUR, AppImage |

Linux needs `python3`, which almost every desktop Linux already has.

## Troubleshooting

<details>
<summary>The menu entry does not show up</summary>

- **Windows 11:** it is under **Show more options**.
- **macOS:** open **System Settings > Keyboard > Keyboard Shortcuts > Services > Files and Folders** and tick **Open as Obsidian Vault**. On older macOS this is in **System Preferences > Keyboard > Shortcuts > Services**.
- **Linux:** close every file manager window and open it again. For Thunar, run `thunar -q`.
</details>

<details>
<summary>Obsidian opens, but not the folder I clicked</summary>

Check the log file, it shows every action and error:

- Windows: `%LOCALAPPDATA%\OpenAsVault\open-as-vault.log`
- macOS: `~/Library/Application Support/OpenAsVault/open-as-vault.log`
- Linux: `~/.local/share/open-as-vault/open-as-vault.log`

Please [open an issue](https://github.com/the-sudipta/open-as-vault/issues/new/choose) and attach it.
</details>

<details>
<summary>I moved or reinstalled Obsidian</summary>

Run the installer again. It finds Obsidian's new location and updates the menu.
</details>

<details>
<summary>Something went wrong with my vault list</summary>

A backup is saved next to the original before every change: `obsidian.json.bak`.
Close Obsidian, then rename the backup to `obsidian.json`.
</details>

## For developers

```text
open-as-vault/
├── windows/            Install.bat, Uninstall.bat and PowerShell scripts
├── macos/              Install.command, Uninstall.command, Quick Action and scripts
├── linux/              Install.sh, Uninstall.sh and scripts
├── tests/              unit tests (Python, Node, PowerShell) and end-to-end tests
├── tools/              release packaging
└── .github/workflows/  tests on real Windows, macOS and Linux, and releases
```

Every feature lives in its own small file, for example `find-obsidian.ps1`,
`context-menu.ps1` and `open-vault.ps1` on Windows.

Run the tests:

```bash
python3 -m unittest discover -s tests          # vault list logic (Linux)
node --test tests/*.test.js                     # vault list logic (macOS)
pwsh -File tests/vault-ps.tests.ps1             # vault list logic (Windows)
bash tests/e2e-linux.sh                         # full Linux flow, in a sandbox
bash tests/e2e-macos.sh                         # full macOS flow (simulated on Linux)
powershell -File tests/e2e-windows.ps1          # full Windows flow, on Windows
```

Build the release zips:

```bash
bash tools/build-release.sh
```

See [CONTRIBUTING.md](CONTRIBUTING.md) to help out.

## License

[MIT](LICENSE) © 2026 Sudipta Kumar Das

If this tool helps your research or work, you can cite it with the
[CITATION.cff](CITATION.cff) file (GitHub shows a **Cite this repository** button).

---

<sub>Open as Vault is an independent, community-made tool. It is not made by,
endorsed by or affiliated with the Obsidian team. "Obsidian" is a
trademark of its owner and is used here only to say which app this tool works with.</sub>
