# SPDX-License-Identifier: AGPL-3.0-or-later
"""HeroFocus (Silo Android cb588a39f / #1099): Up from a detail page's body and every entry into the hero
action row return to the control the viewer last focused there, by identity, else Play; Edition
remembered while hidden lands on Version for that read only; the memory belongs to one title."""
import unittest

from brs import check_cases

FILES = ["components/common/HeroFocus.brs", "components/common/Utils.brs"]

ROW = ["playBtn", "startOverBtn", "editionBtn", "versionBtn", "audioBtn", "subtitlesBtn", "watchlistBtn", "moreBtn"]
LOADING = ["playBtn", "versionBtn", "audioBtn", "subtitlesBtn", "watchlistBtn", "moreBtn"]


def res(target, source):
    return {"target": target, "source": source}


class HeroFocus(unittest.TestCase):
    def test_resolve(self):
        r = "HeroFocus_resolve"
        check_cases(self, FILES, [
            ("nothing remembered: Play", r, ["", ROW], res("playBtn", "play")),
            ("the remembered control", r, ["audioBtn", ROW], res("audioBtn", "remembered")),
            ("Start Over", r, ["startOverBtn", ROW], res("startOverBtn", "remembered")),
            ("the exact selector: Subtitles", r, ["subtitlesBtn", ROW], res("subtitlesBtn", "remembered")),
            ("Version stays Version with editions shown", r, ["versionBtn", ROW], res("versionBtn", "remembered")),
            ("Edition hidden: Version for this read", r, ["editionBtn", LOADING], res("versionBtn", "version")),
            ("Edition shown again: Edition", r, ["editionBtn", ROW], res("editionBtn", "remembered")),
            ("Edition hidden and no Version: Play", r, ["editionBtn", ["playBtn", "moreBtn"]], res("playBtn", "play")),
            ("Start Over gone: Play", r, ["startOverBtn", LOADING], res("playBtn", "play")),
            ("no Play: the first control", r, ["startOverBtn", ["watchlistBtn", "moreBtn"]], res("watchlistBtn", "first")),
            ("an empty row", r, ["playBtn", []], res("", "first")),
            ("a loose row value", r, ["playBtn", None], res("", "first")),
        ])

    def test_memory(self):
        check_cases(self, FILES, [
            ("the same title", "HeroFocus_for", [{"contentId": "series:orbital", "id": "audioBtn"}, "series:orbital"], "audioBtn"),
            ("another title forgets it", "HeroFocus_for", [{"contentId": "series:orbital", "id": "audioBtn"}, "movie:glass-city"], ""),
            ("no memory", "HeroFocus_for", [None, "series:orbital"], ""),
            ("no content id", "HeroFocus_for", [{"contentId": "", "id": "audioBtn"}, ""], ""),
            ("remember", "HeroFocus_remember", ["movie:glass-city", "moreBtn"], {"contentId": "movie:glass-city", "id": "moreBtn"}),
            ("log remembered", "HeroFocus_logText", ["editionBtn", res("versionBtn", "version")], "target=versionBtn (remembered=editionBtn)"),
            ("log play", "HeroFocus_logText", ["", res("playBtn", "play")], "target=playBtn (play)"),
        ])


if __name__ == "__main__":
    unittest.main()
