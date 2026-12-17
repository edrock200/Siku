# SPDX-License-Identifier: AGPL-3.0-or-later
"""A rung picked in the player's Quality menu sends its own bitrate as the cap (Silo Android #1208)."""
import unittest

from brs import check_cases

FILES = ["components/common/Utils.brs", "components/player/PlaybackCaps.brs"]
PICK = {"label": "1080p_high", "kbps": 12000, "fileId": "42"}


class PickedCap(unittest.TestCase):
    def test_cap(self):
        f = "PlaybackCaps_pickedCap"
        check_cases(self, FILES, [
            ("the picked rung on its file sends its own bitrate", f, [PICK, "1080p_high", "42", 6000], 12000),
            ("above the saved cap too, and with no saved cap", f, [PICK, "1080p_high", "42", 0], 12000),
            ("Auto keeps the saved cap", f, [PICK, "auto", "42", 6000], 6000),
            ("another rung (a buffering step-down) keeps the saved cap", f, [PICK, "720p", "42", 6000], 6000),
            ("another file keeps the saved cap", f, [PICK, "1080p_high", "43", 6000], 6000),
            ("no pick", f, [None, "1080p_high", "42", 0], 0),
            ("a rung without a usable bitrate", f, [dict(PICK, kbps=0), "1080p_high", "42", 6000], 6000),
        ])


if __name__ == "__main__":
    unittest.main()
