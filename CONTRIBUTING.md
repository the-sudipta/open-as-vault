# Contributing

Thank you for helping to make Open as Vault better.

## Reporting a problem

Please [open an issue](https://github.com/the-sudipta/open-as-vault/issues/new/choose) and include:

- your system (for example Windows 11 23H2, macOS 14, Ubuntu 24.04 with Files)
- how Obsidian is installed (normal installer, custom folder, Flatpak, Snap, AppImage)
- what you clicked, what you expected and what happened
- the log file (see the Troubleshooting part of the README)

## Code layout

Each system has its own folder: `windows/`, `macos/` and `linux/`.
The two files people double-click (`Install` and `Uninstall`) sit at the top of
each folder. Everything else is in its `scripts/` folder.

The project follows a few simple rules:

1. **One feature, one file.** For example, finding Obsidian, editing the menu and
   opening a vault each live in their own file.
2. **Small functions.** Each function does one job and has a clear name.
3. **Loose coupling.** Files talk to each other through a few clear functions,
   never through each other's internal details.
4. **No admin rights.** Everything is installed for the current user only.
5. **Never lose user data.** Only the `vaults` part of `obsidian.json` may change,
   and a backup must be written first.

## Running the tests

```bash
python3 -m unittest discover -s tests
node --test tests/*.test.js
pwsh -File tests/vault-ps.tests.ps1
bash tests/e2e-linux.sh
bash tests/e2e-macos.sh
```

On Windows, also run:

```powershell
powershell -ExecutionPolicy Bypass -File tests\e2e-windows.ps1
```

Every pull request runs all tests on real Windows, macOS and Linux machines.

## Style

- Shell scripts must pass `shellcheck`.
- PowerShell scripts must pass `Invoke-ScriptAnalyzer -Settings PSScriptAnalyzerSettings.psd1`
  and must work on Windows PowerShell 5.1. Keep `.ps1` files ASCII only.
- macOS scripts must work with the `bash` 3.2 that ships with macOS.

## Making a release

1. Update `VERSION`, `CHANGELOG.md` and `CITATION.cff`.
2. Commit, then create and push a tag such as `v1.1.0`.
3. The release workflow builds the three zip files and publishes the release.
