# SPDX-License-Identifier: AGPL-3.0-or-later
"""Audio language "Original language" (Silo Android #1217, silo-server #6281): x-silo-original and its aliases read as
the unset label, and the Settings picker leads with it, then "Use profile setting", then the languages."""
import unittest

from brs import check_cases

FILES = ["components/common/Settings.brs", "components/common/Utils.brs", "components/common/Content.brs"]
KEY = "playback.audio_language"


class OriginalLanguage(unittest.TestCase):
    def test_cases(self):
        check_cases(self, FILES, [
            ("x-silo-original", "Settings_isOriginalLanguage", ["x-silo-original"], True),
            ("legacy original", "Settings_isOriginalLanguage", ["original"], True),
            ("Jellyfin's OriginalLanguage", "Settings_isOriginalLanguage", [" OriginalLanguage "], True),
            ("a language", "Settings_isOriginalLanguage", ["en"], False),
            ("nothing", "Settings_isOriginalLanguage", [None], False),
            ("alias picks x-silo-original", "Settings_audioLanguagePick", ["original"], "x-silo-original"),
            ("a language stays", "Settings_audioLanguagePick", ["de"], "de"),
            ("unset stays unset", "Settings_audioLanguagePick", [""], ""),
            ("unset label", "Settings_languageLabel", ["", KEY], "Original language"),
            ("alias label", "Settings_languageLabel", ["OriginalLanguage", KEY], "Original language"),
            ("subtitles keep None", "Settings_languageLabel", ["", "playback.subtitle_language"], "None"),
            ("picker leads with Original language, then the profile's", "Settings_languageOptions", [KEY],
             lambda v: [o["value"] for o in v[:3]] == ["x-silo-original", "", "ar"] and v[0]["label"] == "Original language"
             and v[1]["label"] == "Use profile setting" and sum(1 for o in v if o["value"] in ("original", "x-silo-original")) == 1),
            ("subtitle picker unchanged", "Settings_languageOptions", ["playback.subtitle_language"],
             lambda v: v[0] == {"value": "", "label": "None"}),
        ])


if __name__ == "__main__":
    unittest.main()
