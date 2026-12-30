"""Local source drift and reproducibility checks. No Studio connection."""
from contextlib import redirect_stdout
from copy import deepcopy
from io import StringIO
from pathlib import Path
import sys
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "scripts" / "studio"))
import release_inventory as inventory


class ReleaseInventoryTest(unittest.TestCase):
    def test_shared_workspace(self):
        original = inventory.snapshot()
        self.assertIn("src/client/TrainingView.luau", original["scripts"])
        self.assertTrue(all(not Path(path).is_absolute() for path in original["scripts"]))
        with patch.object(inventory, "git", return_value=""):
            changed_index = inventory.snapshot()
        self.assertEqual(original["runtime"], changed_index["runtime"])
        self.assertNotEqual(original["scripts"], changed_index["scripts"])

    def test_source_change_and_missing_file(self):
        before = inventory.snapshot()
        collect = inventory.mapping.collect_local

        def mutate(mappings):
            items = collect(mappings)
            next(iter(items.values()))["text"] += "\n-- test-only in-memory edit"
            return items

        with patch.object(inventory.mapping, "collect_local", mutate):
            after = inventory.snapshot()
        with redirect_stdout(StringIO()) as output:
            self.assertEqual(inventory.verify(before, after), 1)
        self.assertIn("CHANGED src/", output.getvalue())
        with patch.object(inventory.mapping, "collect_local", return_value={}):
            with self.assertRaisesRegex(ValueError, "Missing or duplicate mapping"):
                inventory.snapshot()


if __name__ == "__main__":
    unittest.main()
