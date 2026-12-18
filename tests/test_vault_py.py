"""Unit tests for linux/scripts/vault.py (run: python3 -m unittest discover tests)."""

import json
import os
import shutil
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "linux", "scripts"))

import vault  # noqa: E402

FIXTURE = os.path.join(HERE, "fixtures", "obsidian.json")


class VaultTests(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.mkdtemp()
        self.config = os.path.join(self.folder, "obsidian.json")
        shutil.copy(FIXTURE, self.config)

    def tearDown(self):
        shutil.rmtree(self.folder)

    def load(self):
        with open(self.config, encoding="utf-8") as handle:
            return json.load(handle)

    def test_finds_known_vault_with_trailing_slash(self):
        config = vault.read_config(self.config)
        self.assertEqual(vault.find_vault_id(config, "/notes/Work/"), "1111111111111111")

    def test_case_rules(self):
        config = vault.read_config(self.config)
        self.assertIsNone(vault.find_vault_id(config, "/notes/work"))
        self.assertEqual(vault.find_vault_id(config, "/notes/work", ignore_case=True), "1111111111111111")

    def test_open_ids(self):
        self.assertEqual(vault.open_vault_ids(vault.read_config(self.config)), ["1111111111111111"])

    def test_add_keeps_other_settings_and_writes_backup(self):
        vault.main(["add", self.config, "/notes/New ঘর/", "--reopen", "2222222222222222"])
        data = self.load()
        self.assertTrue(data["updateDisabled"])
        self.assertEqual(data["frame"], "hidden")
        new = [k for k, v in data["vaults"].items() if v["path"] == "/notes/New ঘর"]
        self.assertEqual(len(new), 1)
        self.assertRegex(new[0], r"^[0-9a-f]{16}$")
        self.assertTrue(data["vaults"]["2222222222222222"]["open"])
        self.assertTrue(os.path.isfile(self.config + ".bak"))

    def test_add_existing_returns_same_id_without_writing(self):
        before = os.path.getmtime(self.config)
        config = vault.read_config(self.config)
        self.assertEqual(vault.find_vault_id(config, "/notes/Personal"), "2222222222222222")
        vault.main(["add", self.config, "/notes/Personal"])
        self.assertEqual(os.path.getmtime(self.config), before)
        self.assertFalse(os.path.exists(self.config + ".bak"))

    def test_missing_and_empty_files(self):
        missing = os.path.join(self.folder, "sub", "obsidian.json")
        vault.main(["add", missing, "/x"])
        self.assertEqual(len(self.load_file(missing)["vaults"]), 1)
        empty = os.path.join(self.folder, "empty.json")
        open(empty, "w").close()
        self.assertEqual(vault.read_config(empty), {"vaults": {}})

    def test_root_path_is_kept(self):
        self.assertEqual(vault.normalize("///"), "/")

    def test_rejects_non_object(self):
        with open(self.config, "w") as handle:
            handle.write("[]")
        with self.assertRaises(ValueError):
            vault.read_config(self.config)

    @staticmethod
    def load_file(path):
        with open(path, encoding="utf-8") as handle:
            return json.load(handle)


if __name__ == "__main__":
    unittest.main()
