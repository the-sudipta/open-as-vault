# Changelog

All notable changes to this project are listed here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and the project uses [Semantic Versioning](https://semver.org/).

## [1.0.0] - 2026-12-18

### Added

- "Open as Obsidian Vault" right-click entry for Windows (File Explorer),
  macOS (Finder Quick Action) and Linux (Nautilus, Nemo, Dolphin, Thunar, Caja).
- Opens brand-new folders by adding them to Obsidian's vault list.
- Opens existing vaults by their ID, so two vaults with the same name never mix up.
- Restarts Obsidian safely when a new vault is added while it is running,
  and keeps the vaults that were open.
- Automatic Obsidian detection, including custom install folders, Flatpak, Snap and AppImage.
- Backup of `obsidian.json` before every change.
- One double-click installers and uninstallers. No admin rights needed.
- Unit and end-to-end tests that run on real Windows, macOS and Linux.

[1.0.0]: https://github.com/the-sudipta/open-as-vault/releases/tag/v1.0.0
