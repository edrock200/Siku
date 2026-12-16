# SPDX-License-Identifier: AGPL-3.0-or-later
"""Home Sections layout: this Roku's old copy per server + profile (Settings_homeLayoutFor), imported once,
and the profile's layout on the server (HomeLayout.brs, Silo Android #664)."""
import unittest

from brs import check_cases

FILES = ["components/common/Utils.brs", "components/common/Content.brs", "components/common/Settings.brs"]
A = "http://s:8097|p-owner"
B = "http://s:8097|p-sam"


class HomeLayout(unittest.TestCase):
    def test_read(self):
        f = "Settings_homeLayoutFor"
        stored = {"homeLayouts": [{"key": A, "hidden": ["cw"], "order": ["recent", "cw"]}]}
        legacy = {"hiddenSections": ["x"], "sectionOrder": ["y"]}
        check_cases(self, FILES, [
            ("stored for this profile", f, [stored, A], {"hidden": ["cw"], "order": ["recent", "cw"]}),
            ("another profile starts empty", f, [stored, B], {"hidden": [], "order": []}),
            ("an older build's device-wide lists", f, [legacy, A], {"hidden": ["x"], "order": ["y"]}),
            ("stored wins over the old lists", f, [dict(stored, **legacy), A], {"hidden": ["cw"], "order": ["recent", "cw"]}),
            ("no prefs", f, [None, A], {"hidden": [], "order": []}),
            ("junk entries", f, [{"homeLayouts": ["x", 3, {"key": A, "hidden": "no"}]}, A], {"hidden": [], "order": []}),
        ])


LFILES = ["components/common/Utils.brs", "components/common/HomeLayout.brs"]


def row(id, hidden=False, custom=False, position=0, customized=False, config=None):
    r = {"id": id, "title": id.upper(), "title_key": None, "title_args": None, "hidden": hidden, "is_custom": custom,
         "customized": customized, "position": position}
    if config is not None:
        r["config"] = config
    return r


def ov(id, section_id, position=None, hidden=False, removed=False):
    o = {"id": id, "section_id": section_id, "hidden": hidden, "removed": removed, "section_type": "", "title": "",
         "is_user_added": False, "user_section_type": "", "user_title": ""}
    if position is not None:
        o["position"] = position
    return o


IDS = {"ids": ["n1", "n2", "n3", "n4"], "next": 0}


class ServerHomeLayout(unittest.TestCase):
    """Home rows saved on the server for the profile (Silo Android #664; HomeLayout.brs)."""

    def test_rows(self):
        f = "HomeLayout_rows"
        check_cases(self, LFILES, [
            ("rows kept in order", f, [{"items": [{"id": "cw", "hidden": True, "position": 2}, {"id": "ra", "is_custom": "yes"}]}],
             lambda v: [r["id"] for r in v] == ["cw", "ra"] and v[0]["hidden"] and v[0]["position"] == 2 and not v[1]["is_custom"]),
            ("no item list", f, [{}], None),
            ("a row without an id", f, [{"items": [{"id": ""}]}], None),
            ("a repeated id", f, [{"items": [{"id": "a"}, {"id": "a"}]}], None),
        ])

    def test_overrides_keep_only_write_members(self):
        check_cases(self, LFILES, [
            ("created_at dropped, null position left out", "HomeLayout_overrides",
             [{"items": [{"id": "o1", "section_id": "cw", "position": None, "hidden": True, "created_at": "x", "item_limit": 12}]}],
             lambda v: len(v) == 1 and "created_at" not in v[0] and "position" not in v[0] and v[0]["item_limit"] == 12
             and v[0]["hidden"] is True),
            ("no item list", "HomeLayout_overrides", [{"items": "x"}], None),
        ])

    def test_build_hide_keeps_saved_position(self):
        f = "HomeLayout_buildOverrides"
        rows = [row("a", position=0), row("b", hidden=True, position=5), row("c", position=2)]
        saved = [ov("o-b", "b", position=5), ov("o-x", "gone")]
        check_cases(self, LFILES, [
            ("full page: others first, then the edited row", f, [rows, saved, {"b": True}, False, False, IDS],
             [ov("o-x", "gone"), ov("o-b", "b", position=5, hidden=True)]),
            ("scoped: only the edited row", f, [rows, saved, {"b": True}, False, True, IDS],
             [ov("o-b", "b", position=5, hidden=True)]),
            ("an untouched visible admin row needs no override", f, [rows, [], {"c": True},
             False, True, IDS], []),
            ("hiding a row with no override", f, [[row("a"), row("c", hidden=True)], [], {"c": True}, False, True, IDS],
             [ov("n1", "c", hidden=True)]),
        ])

    def test_build_reorder_writes_positions(self):
        f = "HomeLayout_buildOverrides"
        rows = [row("b"), row("a"), row("k", custom=True)]
        saved = [ov("o-a", "a", hidden=False)]
        check_cases(self, LFILES, [
            ("every listed row gets its index; a custom row without an override is skipped", f,
             [rows, saved, {"a": True, "b": True, "k": True}, True, True, IDS],
             [ov("n1", "b", position=0), ov("o-a", "a", position=1)]),
        ])

    def test_apply_edit(self):
        f = "HomeLayout_applyEdit"
        cur = [row("a"), row("b"), row("c")]
        check_cases(self, LFILES, [
            ("hide", f, [{"order": None, "hidden": {"b": True}}, cur, cur],
             lambda v: [r["hidden"] for r in v] == [False, True, False]),
            ("move writes positions", f, [{"order": ["c", "a", "b"], "hidden": {}}, cur, cur],
             lambda v: [(r["id"], r["position"]) for r in v] == [("c", 0), ("a", 1), ("b", 2)]),
            ("a row gone meanwhile", f, [{"order": None, "hidden": {"z": True}}, cur, cur + [row("z")]], None),
            ("the list changed meanwhile", f, [{"order": ["c", "a", "b"], "hidden": {}}, [row("b"), row("a"), row("c")], cur], None),
            ("a row added meanwhile", f, [{"order": ["c", "a", "b"], "hidden": {}}, cur + [row("d")], cur], None),
        ])

    def test_consistent(self):
        f = "HomeLayout_consistent"
        check_cases(self, LFILES, [
            ("agree", f, [[row("a"), row("b", hidden=True, position=4)], [ov("o", "b", position=4, hidden=True)]], True),
            ("hidden without an override", f, [[row("a", hidden=True)], []], False),
            ("a removed row still listed", f, [[row("a")], [ov("o", "a", removed=True)]], False),
            ("a position the rows do not show", f, [[row("a", position=1)], [ov("o", "a", position=3)]], False),
            ("a custom row without its override", f, [[row("k", custom=True)], []], False),
        ])

    def test_edit_matches_and_follow(self):
        check_cases(self, LFILES, [
            ("the server has the change (an admin row added)", "HomeLayout_editMatches",
             [{"order": ["b", "a"], "hidden": {"a": True}}, [row("b"), row("new"), row("a", hidden=True)]], True),
            ("not landed", "HomeLayout_editMatches", [{"order": None, "hidden": {"a": True}}, [row("a")]], False),
            ("later order wins, visibility merges", "HomeLayout_followedBy",
             [{"order": ["a", "b"], "hidden": {"a": True}}, {"order": None, "hidden": {"b": True}}],
             {"order": ["a", "b"], "hidden": {"a": True, "b": True}}),
        ])

    def test_legacy_edit(self):
        f = "HomeLayout_legacyEdit"
        rows = [row("cw"), row("ra"), row("new"), row("tr")]
        check_cases(self, LFILES, [
            ("known rows take the old order, new rows keep their slots", f,
             [{"order": ["tr", "gone", "cw"], "hidden": ["ra", "gone"]}, rows],
             {"order": ["tr", "ra", "new", "cw"], "hidden": {"ra": True}}),
            ("an order that changes nothing", f, [{"order": ["cw", "tr"], "hidden": []}, rows], {"order": None, "hidden": {}}),
            ("configured on the server", "HomeLayout_configured", [[row("a", customized=True)], []], True),
            ("not configured", "HomeLayout_configured", [[row("a")], []], False),
        ])

    def test_eligible(self):
        f = "HomeLayout_eligible"
        types = {"6": "ebook", "1": "movies"}
        check_cases(self, LFILES, [
            ("no config", f, [row("a"), types], True),
            ("an ebook scope", f, [row("a", config={"media_scope": "ebook"}), types], False),
            ("only a reading library", f, [row("a", config={"filter_library_id": 6}), types], False),
            ("one shown library is enough", f, [row("a", config={"filter_library_ids": [6, 1]}), types], True),
            ("an unknown library shows", f, [row("a", config={"generated_library_id": 9}), types], True),
        ])


if __name__ == "__main__":
    unittest.main()
