# SPDX-License-Identifier: AGPL-3.0-or-later
"""Subs_storedIdOf: a plan inventory row's stored subtitle id is its documented stored_subtitle_id
(silo-server openapi SubtitleInventoryItem, int64, present even without a URL or sync key), else the
older hints: a "stored-<id>" sync key, then the downloaded_subtitle_id pin in its URL."""
import unittest

from brs import check_cases

FILES = ["components/player/SubtitleSuite.brs", "components/common/Settings.brs", "components/common/Utils.brs",
         "components/common/Content.brs"]
URL = "/api/v2/stream/s/subtitles/3.vtt?file_id=42&downloaded_subtitle_id=17&x=1"


class StoredId(unittest.TestCase):
    def test_cases(self):
        c = "Subs_storedIdOf"
        check_cases(self, FILES, [
            ("the documented field (a number)", c, [{"stored_subtitle_id": 23, "sync_key": "stored-9", "url": URL}], "23"),
            ("the field as text", c, [{"stored_subtitle_id": "23"}], "23"),
            ("the field alone: no URL, no sync key (an AI track)", c, [{"stored_subtitle_id": 41}], "41"),
            ("a large int64", c, [{"stored_subtitle_id": 9007199254}], "9007199254"),
            ("older server: the stored- sync key", c, [{"sync_key": "stored-9", "url": URL}], "9"),
            ("older server: the URL pin", c, [{"sync_key": "ext-1", "url": URL}], "17"),
            ("a zero id falls back", c, [{"stored_subtitle_id": 0, "sync_key": "stored-9"}], "9"),
            ("an embedded track has none", c, [{"sync_key": "embedded-2", "url": "/x.vtt?file_id=42"}], ""),
            ("not an object", c, [None], ""),
        ])


if __name__ == "__main__":
    unittest.main()
