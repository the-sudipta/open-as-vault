#!/usr/bin/env python3
"""Read and update Obsidian's vault list (obsidian.json).

Commands:
  find      CONFIG PATH             print the vault id for PATH (nothing if unknown)
  open-ids  CONFIG                  print the ids of vaults that are open right now
  add       CONFIG PATH [--reopen ID ...]
                                    register PATH as a new vault and print its id

Only the "vaults" section is changed. Every other setting is kept as it is,
and a backup is written next to the file as obsidian.json.bak.
"""

import argparse
import json
import os
import secrets
import shutil
import sys
import tempfile
import time


def normalize(path):
    """Remove trailing slashes, but keep "/" as it is."""
    trimmed = path.rstrip("/")
    return trimmed or "/"


def same_path(first, second, ignore_case=False):
    if not first or not second:
        return False
    a, b = normalize(first), normalize(second)
    if ignore_case:
        return a.casefold() == b.casefold()
    return a == b


def read_config(config_file):
    config = {}
    if os.path.isfile(config_file):
        with open(config_file, "r", encoding="utf-8") as handle:
            text = handle.read()
        if text.strip():
            config = json.loads(text)
    if not isinstance(config, dict):
        raise ValueError("obsidian.json does not contain a JSON object")
    if not isinstance(config.get("vaults"), dict):
        config["vaults"] = {}
    return config


def find_vault_id(config, vault_path, ignore_case=False):
    for vault_id, entry in config["vaults"].items():
        if isinstance(entry, dict) and same_path(entry.get("path"), vault_path, ignore_case):
            return vault_id
    return None


def open_vault_ids(config):
    return [vault_id for vault_id, entry in config["vaults"].items()
            if isinstance(entry, dict) and entry.get("open") is True]


def new_vault_id(config):
    while True:
        vault_id = secrets.token_hex(8)
        if vault_id not in config["vaults"]:
            return vault_id


def add_vault(config, vault_path, reopen_ids=()):
    vault_id = new_vault_id(config)
    config["vaults"][vault_id] = {"path": normalize(vault_path), "ts": int(time.time() * 1000)}
    for other_id in reopen_ids:
        entry = config["vaults"].get(other_id)
        if isinstance(entry, dict):
            entry["open"] = True
    return vault_id


def save_config(config, config_file):
    folder = os.path.dirname(config_file) or "."
    os.makedirs(folder, exist_ok=True)
    if os.path.isfile(config_file):
        shutil.copy2(config_file, config_file + ".bak")
    text = json.dumps(config, ensure_ascii=False, separators=(",", ":"))
    handle, temp_path = tempfile.mkstemp(dir=folder, prefix=".obsidian-", suffix=".tmp")
    with os.fdopen(handle, "w", encoding="utf-8") as temp:
        temp.write(text)
    os.replace(temp_path, config_file)


def parse_args(argv):
    parser = argparse.ArgumentParser(description="Manage Obsidian's vault list.")
    parser.add_argument("--ignore-case", action="store_true",
                        help="compare folder paths without case (macOS style)")
    commands = parser.add_subparsers(dest="command", required=True)

    find = commands.add_parser("find")
    find.add_argument("config")
    find.add_argument("path")

    open_ids = commands.add_parser("open-ids")
    open_ids.add_argument("config")

    add = commands.add_parser("add")
    add.add_argument("config")
    add.add_argument("path")
    add.add_argument("--reopen", nargs="*", default=[])
    return parser.parse_args(argv)


def main(argv=None):
    args = parse_args(sys.argv[1:] if argv is None else argv)
    config = read_config(args.config)

    if args.command == "find":
        vault_id = find_vault_id(config, args.path, args.ignore_case)
        if vault_id:
            print(vault_id)
    elif args.command == "open-ids":
        for vault_id in open_vault_ids(config):
            print(vault_id)
    elif args.command == "add":
        vault_id = find_vault_id(config, args.path, args.ignore_case)
        if not vault_id:
            vault_id = add_vault(config, args.path, args.reopen)
            save_config(config, args.config)
        print(vault_id)
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, ValueError) as error:
        print(f"vault.py: {error}", file=sys.stderr)
        sys.exit(1)
