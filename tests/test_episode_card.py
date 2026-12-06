# SPDX-License-Identifier: AGPL-3.0-or-later
"""Episode poster cards (Silo Android be26d2e2e / #1055): an episode card leads with its series and puts
"S01E02 • Pilot" on its one-line caption; a title that only repeats the series name is dropped; an
episode without a series title keeps its own title (Content_episodeCardLabel / Content_episodeCaption)."""
import unittest

from brs import check_cases

FILES = ["components/common/Content.brs", "components/common/EpisodeLabel.brs", "components/common/EpisodeRange.brs", "components/common/Utils.brs"]


def item(t, title, series):
    d = {"type": t, "title": title}
    if series is not None:
        d["series_title"] = series
    return d


def label(series, ep):
    return {"seriesTitle": series, "episodeTitle": ep}


class EpisodeCard(unittest.TestCase):
    def test_label(self):
        c = "Content_episodeCardLabel"
        check_cases(self, FILES, [
            ("series and episode title", c, [item("episode", "Pilot", "Running Show")], label("Running Show", "Pilot")),
            ("a title repeating the series is dropped", c, [item("episode", "running show ", "Running Show")], label("Running Show", "")),
            ("a blank title", c, [item("episode", " ", "Running Show")], label("Running Show", "")),
            ("no series title: unchanged", c, [item("episode", "Pilot", None)], None),
            ("a blank series title", c, [item("episode", "Pilot", "  ")], None),
            ("a movie", c, [item("movie", "Heat", "Some Collection")], None),
            ("a series", c, [item("series", "Running Show", "Running Show")], None),
            ("type case", c, [item("Episode", "Pilot", "Running Show")], label("Running Show", "Pilot")),
            ("not an object", c, [None], None),
        ])

    def test_caption(self):
        c = "Content_episodeCaption"
        check_cases(self, FILES, [
            ("code and title", c, ["S01E02", "Pilot"], "S01E02 • Pilot"),
            ("code only", c, ["S01E02", ""], "S01E02"),
            ("title only", c, ["", "Pilot"], "Pilot"),
            ("an air date", c, ["Nov 20, 2026", "Game Day"], "Nov 20, 2026 • Game Day"),
            ("no FSI/PDI marks", c, ["S01E02", "Pilot"], lambda v: "⁨" not in v and "⁩" not in v),
        ])


if __name__ == "__main__":
    unittest.main()
