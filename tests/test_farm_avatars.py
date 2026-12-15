# SPDX-License-Identifier: AGPL-3.0-or-later
"""FarmAvatars: Silo's farm profile pictures (Silo Android #1204 / #1225, silo-roku #154 / #170). The server lists
farm_avatars_supported on GET /api/v2/profiles, hosts <base>/profile-avatars/<id>.png, takes avatar "preset:<id>" and
lists the pictures with translated labels at GET /api/v2/profiles/avatar-catalog; an edit sends avatar only when the
choice changed ("" clears it)."""
import unittest

from brs import check_cases

FILES = ["components/common/FarmAvatars.brs", "components/common/Utils.brs"]


def preset(pid, label="L", url=None):
    return {"id": pid, "label": label, "url": url if url is not None else "/profile-avatars/%s.png" % pid}


class FarmAvatars(unittest.TestCase):
    def test_bundled(self):
        check_cases(self, FILES, [
            ("five categories", "FarmAv_bundled", [], lambda v: [c["id"] for c in v] == ["animals", "farmers", "harvest", "buildings", "machines"]),
            ("40 pictures with full ids", "FarmAv_bundled", [],
             lambda v: sum(len(c["items"]) for c in v) == 40 and v[1]["items"][0]["id"] == "farm-bea" and v[0]["items"][0]["label"] == ""),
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

    def test_ids(self):
        c = "FarmAv_isFarmId"
        check_cases(self, FILES, [
            ("farm-cow", c, ["farm-cow"], True),
            ("hyphenated", c, ["farm-barn-owl"], True),
            ("digits", c, ["farm-cat2"], True),
            ("no name", c, ["farm-"], False),
            ("double hyphen", c, ["farm--cow"], False),
            ("trailing hyphen", c, ["farm-cow-"], False),
            ("capitals", c, ["farm-Cow"], False),
            ("a path", c, ["farm-../x"], False),
            ("not farm", c, ["avataaars-1"], False),
            ("not a string", c, [3], False),
        ])

    def test_catalog(self):
        c = "FarmAv_fromCatalog"
        good = {"categories": [
            {"id": "animals", "label": "Tiere", "presets": [preset("farm-cow", "Kuh"), preset("farm-hen", "Huhn")]},
            {"id": "new", "label": "Neu", "presets": [preset("farm-barn-owl", "Schleiereule")]},
        ]}
        mixed = {"categories": [
            {"id": "a", "label": "A", "presets": [preset("farm-cow"), preset("farm-cow"), preset("farm-pig", ""),
                                                  preset("farm-hen", url="/elsewhere/farm-hen.png"), preset("../x"), "junk"]},
            {"id": "", "label": "B", "presets": [preset("farm-duck")]},
            {"id": "c", "label": "C", "presets": [preset("farm-cow")]},
            {"id": "d", "label": "D", "presets": [preset("farm-goat")]},
        ]}
        check_cases(self, FILES, [
            ("server order and labels", c, [good],
             lambda v: [x["id"] for x in v] == ["animals", "new"] and v[0]["label"] == "Tiere" and v[0]["items"][1] == {"id": "farm-hen", "label": "Huhn"}
             and v[1]["items"][0]["id"] == "farm-barn-owl"),
            ("bad pictures, blank and duplicate-only categories dropped", c, [mixed],
             lambda v: [x["id"] for x in v] == ["a", "d"] and [i["id"] for i in v[0]["items"]] == ["farm-cow"]),
            ("empty", c, [{"categories": []}], []),
            ("malformed", c, [{"categories": "x"}], []),
            ("no body", c, [None], []),
        ])

    def test_refs(self):
        cats = [{"id": "animals", "label": "", "items": [{"id": "farm-cow", "label": ""}]},
                {"id": "machines", "label": "", "items": [{"id": "farm-loader", "label": ""}]}]
        check_cases(self, FILES, [
            ("ref", "FarmAv_ref", ["farm-cow"], "preset:farm-cow"),
            ("no id", "FarmAv_ref", [""], ""),
            ("id of a farm ref", "FarmAv_idOf", ["preset:farm-tractor"], "farm-tractor"),
            ("a newer farm preset still counts", "FarmAv_idOf", ["preset:farm-barn-owl"], "farm-barn-owl"),
            ("an older preset", "FarmAv_idOf", ["preset:avataaars-abc"], ""),
            ("an upload", "FarmAv_idOf", ["upload:1234"], ""),
            ("nothing", "FarmAv_idOf", [None], ""),
            ("category of a machine", "FarmAv_categoryIndexFor", [cats, "preset:farm-loader"], 1),
            ("unlisted: the first", "FarmAv_categoryIndexFor", [cats, "preset:farm-barn-owl"], 0),
            ("none: the first", "FarmAv_categoryIndexFor", [cats, ""], 0),
        ])

    def test_url(self):
        c = "FarmAv_url"
        check_cases(self, FILES, [
            ("base", c, ["https://silo.example.com", "farm-cow"], "https://silo.example.com/profile-avatars/farm-cow.png"),
            ("a path prefix stays", c, ["https://example.com/silo/", "farm-barn"], "https://example.com/silo/profile-avatars/farm-barn.png"),
            ("no base", c, ["", "farm-cow"], ""),
            ("not a farm id", c, ["https://silo.example.com", "../x"], ""),
            ("catalog path", "FarmAv_catalogPath", ["pt-BR"], "/api/v2/profiles/avatar-catalog?locale=pt-BR"),
        ])

    def test_toggle_and_edit(self):
        check_cases(self, FILES, [
            ("pick", "FarmAv_toggle", ["", "farm-cow"], "preset:farm-cow"),
            ("pick another", "FarmAv_toggle", ["preset:farm-cow", "farm-pig"], "preset:farm-pig"),
            ("OK again clears", "FarmAv_toggle", ["preset:farm-cow", "farm-cow"], ""),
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
