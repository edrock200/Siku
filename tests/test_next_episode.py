# SPDX-License-Identifier: AGPL-3.0-or-later
"""Settings › Playback › Next episode: Auto-play / Ask / Off (Silo Android #1270, silo-roku #182)."""
import unittest

from brs import check_cases

FILES = ["components/common/Settings.brs", "components/common/Utils.brs", "components/common/Content.brs"]


class NextEpisodeMode(unittest.TestCase):
    def test_mode(self):
        f = "Settings_nextEpisodeMode"
        check_cases(self, FILES, [
            ("Off wins over auto-play", f, [False, True], "off"),
            ("auto-play", f, [True, True], "auto"),
            ("ask", f, [True, False], "ask"),
        ])


if __name__ == "__main__":
    unittest.main()
