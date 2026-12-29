"""Fail-closed canonical Studio and Rojo routing tests; no live mutations."""
import json
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "scripts" / "studio"))
from sync_studio_mcp import CANONICAL_PLACE_ID, CANONICAL_UNIVERSE_ID, McpError, pick_studio
from verify_rojo import validate_handshake


def entry(**changes):
    return dict(
        id="canonical",
        placeId=CANONICAL_PLACE_ID,
        universeId=CANONICAL_UNIVERSE_ID,
        persistedToCloud=True,
        mode="Edit",
    ) | changes


class FakeMcp:
    def __init__(self, entries):
        self.entries = entries

    def call(self, name, arguments):
        assert name == "list_roblox_studios" and arguments == {}
        return json.dumps({"studios": self.entries})


class CanonicalWorkspaceTests(unittest.TestCase):
    def test_canonical_edit_selected_even_with_unrelated_session(self):
        self.assertEqual(pick_studio(FakeMcp([entry(id="local", placeId=0), entry()])), "canonical")

    def test_refuse_explicit_wrong_session(self):
        with self.assertRaises(McpError):
            pick_studio(FakeMcp([entry(id="local", placeId=0), entry()]), studio_id="local")

    def test_refuse_alternate_place_argument(self):
        with self.assertRaises(McpError):
            pick_studio(FakeMcp([entry()]), place_id=125122094923832)

    def test_refuse_unverified_mode_or_identity(self):
        for changes in [
            {"placeId": 0}, {"universeId": 0}, {"persistedToCloud": False}, {"mode": "Play"},
        ]:
            with self.subTest(changes=changes), self.assertRaises(McpError):
                pick_studio(FakeMcp([entry(**changes)]))

    def test_refuse_ambiguous_canonical_sessions(self):
        with self.assertRaises(McpError):
            pick_studio(FakeMcp([entry(), entry(id="duplicate")]))

    def test_explicit_verified_canonical_session(self):
        self.assertEqual(pick_studio(FakeMcp([entry()]), studio_id="canonical"), "canonical")

    def test_mobile_landscape_on_entry(self):
        root = Path(__file__).resolve().parents[1]
        project = json.loads((root / "default.project.json").read_text(encoding="utf-8"))
        self.assertEqual(
            project["tree"]["StarterGui"]["$properties"]["ScreenOrientation"],
            "LandscapeSensor",
        )
        startup = (root / "src/replicatedFirst/Startup.client.luau").read_text(encoding="utf-8")
        self.assertIn("pg.ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor", startup)
        self.assertLess(startup.index("pg.ScreenOrientation ="), startup.index('Instance.new("ScreenGui")'))

    def test_rojo_requires_exact_single_place(self):
        valid = {"projectName": "VANTA_FRONT", "expectedPlaceIds": [CANONICAL_PLACE_ID], "serverVersion": "7.7.1"}
        self.assertEqual(validate_handshake(valid), "7.7.1")
        for changes in [
            {"projectName": "VANTA_FRONT_TEST"}, {"expectedPlaceIds": []},
            {"expectedPlaceIds": [CANONICAL_PLACE_ID, 0]}, {"serverVersion": None},
        ]:
            with self.subTest(changes=changes), self.assertRaises(ValueError):
                validate_handshake(valid | changes)


if __name__ == "__main__":
    unittest.main()
