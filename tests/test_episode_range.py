# SPDX-License-Identifier: AGPL-3.0-or-later
"""Multi-episode videos (Silo Android #1098, silo-roku 4a3b767 / #114; components/common/EpisodeRange.brs).

The server lists a file such as S12E15-E16 once, as its first episode, with `episode_number_end`
and the later episodes in `spanned_episodes`. Cards and labels name the range, the rail says
"2 episodes", an episode page offers a tab per episode when the descriptions differ, and a folded
episode (no row of its own) is found through the row whose video plays it."""
import unittest

from brs import check_cases

FILES = ["components/common/EpisodeRange.brs", "components/common/EpisodeLabel.brs",
         "components/common/SeriesReturn.brs", "components/common/Content.brs", "components/common/Utils.brs"]


def row(cid, season=12, episode=15, end=None, spanned=None, title="Pilot", overview="One."):
    d = {"content_id": cid, "season_number": season, "episode_number": episode, "title": title, "overview": overview}
    if end is not None:
        d["episode_number_end"] = end
    if spanned is not None:
        d["spanned_episodes"] = spanned
    return d


def span(cid, n, title="Two", overview="Two.", mt=None):
    d = {"content_id": cid, "episode_number": n, "title": title, "overview": overview}
    if mt is not None:
        d["machine_translated_fields"] = mt
    return d


PAIR = row("e15", end=16, spanned=[span("e16", 16)])
SAME = row("e15", end=16, spanned=[span("e16", 16, overview=" One. ")])
SINGLE = row("e14", episode=14)
RANGE_ONLY = row("e15", end=16)
SPAN_ONLY = row("e15", spanned=[span("e16", 16)])
BACKWARDS = row("e15", end=15, spanned=[span("e16", 16)])
ROWS = [SINGLE, PAIR, row("e17", episode=17)]


class Range(unittest.TestCase):
    def test_end_and_count(self):
        check_cases(self, FILES, [
            ("a pair ends at 16", "EpRange_end", [PAIR], 16),
            ("a single episode", "EpRange_end", [SINGLE], -1),
            ("a range without spanned episodes is single", "EpRange_end", [RANGE_ONLY], -1),
            ("spanned episodes without a range is single", "EpRange_end", [SPAN_ONLY], -1),
            ("an end not past the start is single", "EpRange_end", [BACKWARDS], -1),
            ("a spanned episode without an id is dropped", "EpRange_end", [row("x", end=16, spanned=[{"episode_number": 16}])], -1),
            ("not an object", "EpRange_end", [None], -1),
            ("a pair counts 2", "EpRange_count", [PAIR], 2),
            ("a single counts 1", "EpRange_count", [SINGLE], 1),
        ])

    def test_parts(self):
        check_cases(self, FILES, [
            ("the row first, then its spanned episodes", "EpRange_parts", [row("e1", 1, 1, end=2, spanned=[span("e2", 2, mt=["overview"])])],
             [{"id": "e1", "number": 1, "title": "Pilot", "overview": "One.", "machineTranslated": False},
              {"id": "e2", "number": 2, "title": "Two", "overview": "Two.", "machineTranslated": True}]),
            ("none for a single episode", "EpRange_parts", [SINGLE], []),
        ])

    def test_parts_differ(self):
        check_cases(self, FILES, [
            ("different descriptions: tabs", "EpRange_partsDiffer", [[{"overview": "a"}, {"overview": "b"}]], True),
            ("the same description, trimmed: no tabs", "EpRange_partsDiffer", [[{"overview": "a"}, {"overview": " a "}]], False),
            ("none has one: no tabs", "EpRange_partsDiffer", [[{"overview": ""}, {}]], False),
            ("one part", "EpRange_partsDiffer", [[{"overview": "a"}]], False),
        ])

    def test_lookup(self):
        check_cases(self, FILES, [
            ("a row's own id", "EpRange_rowIndex", [ROWS, "e17"], 2),
            ("a folded episode's row", "EpRange_rowIndex", [ROWS, "e16"], 1),
            ("an unknown id", "EpRange_rowIndex", [ROWS, "e99"], -1),
            ("empty id", "EpRange_rowIndex", [ROWS, ""], -1),
            ("anchor: only folded ids", "EpRange_anchorIndex", [ROWS, "e15"], -1),
            ("a series return to a folded episode lands on its row", "SeriesReturn_indexIn", [{"episodeId": "e16"}, ROWS], 1),
        ])


class Labels(unittest.TestCase):
    def test_codes(self):
        f = "EpLabel_of"
        check_cases(self, FILES, [
            ("card tag", f, [PAIR, "tag"], "S12E15–E16"),
            ("short", f, [PAIR, "short"], "S12 · E15–E16"),
            ("spaced", f, [PAIR, "spaced"], "S12 E15–E16"),
            ("dotted", f, [PAIR, "dotted"], "S12·E15–E16"),
            ("tag pads both numbers", f, [row("a", 1, 4, end=5, spanned=[span("b", 5)]), "tag"], "S01E04–E05"),
            ("a single episode keeps its code", f, [SINGLE, "tag"], "S12E14"),
            ("a range without spanned episodes keeps the single code", f, [RANGE_ONLY, "tag"], "S12E15"),
            ("rail caption", "Content_episodeCaptionTitle", [PAIR], "S12E15–E16 · Pilot"),
            ("a date-labeled series keeps its date", f, [dict(PAIR, episode_labels="air_date", air_date="2026-11-20"), "tag"], "Nov 20, 2026"),
        ])


if __name__ == "__main__":
    unittest.main()
