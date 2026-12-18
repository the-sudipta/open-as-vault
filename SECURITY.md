# Security Policy

## Supported versions

Only the latest release receives fixes.

## Reporting a vulnerability

Please do **not** open a public issue for security problems.
Use GitHub's private reporting instead:
**Security** tab > **Report a vulnerability** on
[this repository](https://github.com/the-sudipta/open-as-vault/security/advisories/new).

You can expect a first reply within 7 days.

## What this tool does on your computer

- It writes only to your own user account: no admin rights and no sudo.
- It changes only the `vaults` section of Obsidian's `obsidian.json`, after making a backup.
- It does not connect to the internet and does not collect any data.
- All scripts are plain text, so you can read every line before running them.
