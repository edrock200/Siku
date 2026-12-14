# SPDX-License-Identifier: AGPL-3.0-or-later
"""PlayerSeekReanchor's pure decisions: which seeks the server re-anchors, the lead-in a copy
remux's reanchor asks for (adapted from Silo-Server/silo-roku 01a0f42), and what a mount's first
"playing" does about where Roku opened the load."""
import unittest

from brs import check_cases

FILES = ["components/player/PlayerSeekReanchor.brs", "components/player/PlaybackCaps.brs", "components/common/Utils.brs"]

COPY = {"delivery": "server_remux_hls", "timeline": {"timeline_offset_seconds": 600, "seek_window_start_seconds": 600,
                                                    "can_seek_anywhere": False}}


class SeekReanchor(unittest.TestCase):
    def test_copy_remux(self):
        c = "SeekReanchor_isCopyRemux"
        check_cases(self, FILES, [
            ("a copy remux", c, [{"delivery": "server_remux_hls"}], True),
            ("its progressive kin", c, [{"delivery": "server_remux_progressive"}], True),
            ("a transcode", c, [{"delivery": "server_transcode_hls"}], False),
            ("an original", c, [{"delivery": "original_http"}], False),
            ("no delivery", c, [{}], False),
            ("no plan", c, [None], False),
        ])

    def test_complete_playlist(self):
        """silo-server #5776 / silo-roku #167 (AG-666): a complete copy playlist seeks locally."""
        whole = {"delivery": "server_remux_hls", "timeline": {"timeline_offset_seconds": 0, "can_seek_anywhere": True}}
        window = {"delivery": "server_remux_hls", "timeline": {"timeline_offset_seconds": 596, "seek_window_start_seconds": 596,
                                                              "seek_window_end_seconds": 7200, "can_seek_anywhere": False}}
        check_cases(self, FILES, [
            ("can_seek_anywhere true: complete", "SeekReanchor_isComplete", [whole], True),
            ("both window ends: complete", "SeekReanchor_isComplete", [window], True),
            ("an older server's copy grows", "SeekReanchor_isComplete", [COPY], False),
            ("no timeline", "SeekReanchor_isComplete", [{"delivery": "server_remux_hls"}], False),
            ("a growing copy", "SeekReanchor_isGrowingCopy", [COPY], True),
            ("a complete copy is not growing", "SeekReanchor_isGrowingCopy", [whole], False),
            ("a transcode is not a growing copy", "SeekReanchor_isGrowingCopy", [{"delivery": "server_transcode_hls"}], False),
            ("inside a resume window: local", "SeekReanchor_decide", [window, 703.0, 650.0], ""),
            ("below a resume window: reanchor", "SeekReanchor_decide", [window, 561.5, 650.0], "outside_window"),
            ("far ahead on a whole copy: local", "SeekReanchor_decide", [whole, 1239.0, 40.0], ""),
            # startAction gets the growing flag: a complete copy opened late seeks back locally
            ("a complete copy opened late seeks back", "SeekReanchor_startAction", [10.0, 0.5, False, False, True], "seek"),
        ])

    def test_lead_position(self):
        c = "SeekReanchor_leadPosition"
        check_cases(self, FILES, [
            ("10 s before the target", c, [1800.0], lambda v: abs(v - 1790) < 0.001),
            ("never below the start", c, [4.0], lambda v: v == 0),
            ("exactly the lead", c, [10.0], lambda v: v == 0),
        ])

    def test_decide(self):
        c = "SeekReanchor_decide"
        check_cases(self, FILES, [
            ("before the window", c, [COPY, 100.0, 700.0], "outside_window"),
            ("inside the proven extent", c, [COPY, 650.0, 700.0], ""),
            ("past the proven extent", c, [COPY, 900.0, 700.0], "unknown_window"),
            ("no timeline keeps the Video seek", c, [{"delivery": "server_transcode_hls"}, 900.0, 700.0], ""),
        ])

    def test_start_action(self):
        c = "SeekReanchor_startAction"
        # position, start, leadIn, copyRemux, canReanchor
        check_cases(self, FILES, [
            ("landed within 3 s", c, [1801.0, 1800.0, False, True, True], ""),
            ("a lead-in landed at its segment's start", c, [1799.0, 1800.0, True, True, True], ""),
            ("a copy remux opened late reanchors", c, [1806.0, 1800.0, False, True, True], "reanchor"),
            ("not when a reanchor cannot be sent", c, [1806.0, 1800.0, False, True, False], "seek"),
            ("not twice: a late lead-in seeks back", c, [1806.0, 1800.0, True, True, True], "seek"),
            ("under the lead a late copy remux plays on", c, [10.0, 0.5, False, True, True], "late"),
            ("a late lead-in under the lead plays on", c, [14.0, 4.5, True, True, True], "late"),
            ("from 0, joined 10 s in: no reanchor", c, [10.0, 0.0, False, True, True, 0.0], "late"),
            ("an early resume joined past 13 s reanchors once", c, [14.0, 6.0, False, True, True, 4.0], "reanchor"),
            ("an early resume joined under 13 s plays on", c, [12.5, 6.0, False, True, True, 4.0], "late"),
            ("an early resume that cannot reanchor plays on", c, [14.0, 6.0, False, True, False, 4.0], "late"),
            ("a transcode under the lead still seeks back", c, [7.0, 0.5, False, False, True], "seek"),
            ("a lead-in opened at the stream's origin seeks forward", c, [1790.0, 1800.0, True, True, True], "seek_forward"),
            ("another load opened short seeks there", c, [1790.0, 1800.0, False, True, True], "seek"),
            ("a transcode opened late seeks back", c, [1806.0, 1800.0, False, False, True], "seek"),
        ])

    def test_holds(self):
        check_cases(self, FILES, [
            ("a far target holds", "SeekReanchor_holds", [1800.0], True),
            ("the lead holds", "SeekReanchor_holds", [10.0], True),
            ("under the lead no hold", "SeekReanchor_holds", [4.5], False),
            ("zero no hold", "SeekReanchor_holds", [0.0], False),
        ])

    def test_landed_and_format(self):
        check_cases(self, FILES, [
            ("within 3 s landed", "SeekReanchor_landed", [1802.5, 1800.0], True),
            ("moving is not landing", "SeekReanchor_landed", [1796.0, 1800.0], False),
            ("tenths", "SeekReanchor_fmt", [1800.06], "1800.1"),
            ("zero", "SeekReanchor_fmt", [0], "0.0"),
            ("negative", "SeekReanchor_fmt", [-2.25], "-2.3"),
            ("a string number", "SeekReanchor_fmt", ["12.5"], "12.5"),
        ])


if __name__ == "__main__":
    unittest.main()
