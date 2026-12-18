#!/usr/bin/env python3
"""Add or remove the "Open as Obsidian Vault" custom action in Thunar (XFCE).

Usage:
  thunar.py add    UCA_FILE COMMAND ICON
  thunar.py remove UCA_FILE
"""

import os
import sys
import xml.etree.ElementTree as ElementTree

UNIQUE_ID = "open-as-obsidian-vault"
ACTION_NAME = "Open as Obsidian Vault"
DESCRIPTION = "Open this folder as an Obsidian vault"


def load(uca_file):
    if os.path.isfile(uca_file) and os.path.getsize(uca_file) > 0:
        return ElementTree.parse(uca_file)
    return ElementTree.ElementTree(ElementTree.Element("actions"))


def remove_action(tree):
    root = tree.getroot()
    removed = 0
    for action in list(root.findall("action")):
        if action.findtext("unique-id") == UNIQUE_ID:
            root.remove(action)
            removed += 1
    return removed


def add_action(tree, command, icon):
    remove_action(tree)
    action = ElementTree.SubElement(tree.getroot(), "action")
    for tag, text in (("icon", icon), ("name", ACTION_NAME), ("submenu", ""),
                      ("unique-id", UNIQUE_ID), ("command", command),
                      ("description", DESCRIPTION), ("range", ""), ("patterns", "*")):
        ElementTree.SubElement(action, tag).text = text
    ElementTree.SubElement(action, "directories")


def save(tree, uca_file):
    os.makedirs(os.path.dirname(uca_file) or ".", exist_ok=True)
    if hasattr(ElementTree, "indent"):
        ElementTree.indent(tree, space="\t")
    tree.write(uca_file, encoding="UTF-8", xml_declaration=True)


def main(argv):
    if len(argv) == 4 and argv[0] == "add":
        tree = load(argv[1])
        add_action(tree, argv[2], argv[3])
        save(tree, argv[1])
        return 0
    if len(argv) == 2 and argv[0] == "remove":
        if not os.path.isfile(argv[1]):
            return 0
        tree = load(argv[1])
        if remove_action(tree):
            save(tree, argv[1])
        return 0
    print(__doc__, file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
