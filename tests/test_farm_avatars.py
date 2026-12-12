# SPDX-License-Identifier: AGPL-3.0-or-later
"""FarmAvatars: Silo's farm profile pictures (Silo Android #1204, silo-roku #154). The server lists
farm_avatars_supported on GET /api/v2/profiles, hosts <base>/profile-avatars/farm-<id>.png and takes
avatar "preset:farm-<id>"; an edit sends avatar only when the choice changed ("" clears it)."""
import unittest

from brs import check_cases

FILES = ["components/common/FarmAvatars.brs"]


class FarmAvatars(unittest.TestCase):
    def test_catalog(self):
        check_cases(self, FILES, [
            ("five categories", "FarmAv_categories", [], lambda v: [c["id"] for c in v] == ["animals", "farmers", "harvest", "buildings", "machines"]),
            ("40 pictures, Android's order", "FarmAv_categories", [], lambda v: sum(len(c["items"]) for c in v) == 40 and v[1]["items"][0] == "bea"),
        ])

    def test_supported(self):
        c = "FarmAv_supported"
        check_cases(self, FILES, [
            ("true", c, [{"items": [], "farm_avatars_supported": True}], True),
            ("false", c, [{"items": [], "farm_avatars_supported": False}], False),
            ("missing (an older server)", c, [{"items": []}], False),
            ("a string is not true", c, [{"farm_avatars_supported": "true"}], False),
            ("no body", c, [None], False),
        ])

    def test_refs(self):
        check_cases(self, FILES, [
            ("ref", "FarmAv_ref", ["cow"], "preset:farm-cow"),
            ("no id", "FarmAv_ref", [""], ""),
            ("id of a farm ref", "FarmAv_idOf", ["preset:farm-tractor"], "tractor"),
            ("an unknown farm id", "FarmAv_idOf", ["preset:farm-dragon"], ""),
            ("an older preset", "FarmAv_idOf", ["preset:avataaars-abc"], ""),
            ("an upload", "FarmAv_idOf", ["upload:1234"], ""),
            ("nothing", "FarmAv_idOf", [None], ""),
            ("category of a farmer", "FarmAv_categoryIndexFor", ["preset:farm-mei"], 1),
            ("category of a machine", "FarmAv_categoryIndexFor", ["preset:farm-loader"], 4),
            ("none: the first", "FarmAv_categoryIndexFor", [""], 0),
        ])

    def test_url(self):
        c = "FarmAv_url"
        check_cases(self, FILES, [
            ("base", c, ["https://silo.example.com", "cow"], "https://silo.example.com/profile-avatars/farm-cow.png"),
            ("a path prefix stays", c, ["https://example.com/silo/", "barn"], "https://example.com/silo/profile-avatars/farm-barn.png"),
            ("no base", c, ["", "cow"], ""),
            ("no id", c, ["https://silo.example.com", ""], ""),
        ])

    def test_toggle_and_edit(self):
        check_cases(self, FILES, [
            ("pick", "FarmAv_toggle", ["", "cow"], "preset:farm-cow"),
            ("pick another", "FarmAv_toggle", ["preset:farm-cow", "pig"], "preset:farm-pig"),
            ("OK again clears", "FarmAv_toggle", ["preset:farm-cow", "cow"], ""),
            ("unchanged: left out", "FarmAv_editValue", ["preset:farm-cow", "preset:farm-cow"], None),
            ("none before, none now: left out", "FarmAv_editValue", [None, ""], None),
            ("changed", "FarmAv_editValue", ["preset:farm-cow", "preset:farm-hen"], "preset:farm-hen"),
            ("cleared", "FarmAv_editValue", ["preset:farm-cow", ""], ""),
            ("an upload replaced", "FarmAv_editValue", ["upload:1", "preset:farm-barn"], "preset:farm-barn"),
        ])

    def test_window(self):
        c = "FarmAv_windowStart"
        check_cases(self, FILES, [
            ("fits: from 0", c, [0, 3, 12, 12], 0),
            ("16 farmers, focus 12: moves one", c, [0, 12, 16, 12], 1),
            ("focus at the end", c, [0, 15, 16, 12], 4),
            ("back left: follows", c, [4, 2, 16, 12], 2),
            ("inside the window: stays", c, [3, 8, 16, 12], 3),
        ])


if __name__ == "__main__":
    unittest.main()
