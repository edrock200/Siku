# SPDX-License-Identifier: AGPL-3.0-or-later
"""Editions and Version Auto within one (Silo Android #899, a port of DetailVersionSelectorTest and
PlaybackEditionsTest): Edition picks the cut, Auto picks a first-part file of that cut for the quality
preference, and Play sends the shown file unless it is the last-played Auto file. Since Silo Android
ecd342310 / #1133 and silo-roku cbdaf13 / #128 both trust the server's order: the page opens on the
last-played edition (last_edition_key, then last_file_id), else the first edition in server order
(playback_variants, else first appearance in versions), and Auto is the first file in server order the
preference allows, else the first of the lowest resolution above it, else the first file."""
import unittest

from brs import check_cases

FILES = ["components/common/Edition.brs", "tests/edition_io.brs", "components/common/Utils.brs"]


def fv(fid, resolution=None, key=None, raw=None, hdr=False, size=1, kind=None, part=None):
    v = {"file_id": str(fid), "hdr": hdr, "file_size": size}
    if resolution is not None:
        v["resolution"] = resolution
    if key is not None:
        v["edition_key"] = key
    if raw is not None:
        v["edition_raw"] = raw
    if kind is not None:
        v["presentation_kind"] = kind
        v["presentation_part_index"] = part
    return v


# The issue's example: Theatrical in 4K and 1080p, Extended in 1080p only.
T4K = fv(1, "2160p", "theatrical", "Theatrical")
T1080 = fv(2, "1080p", "theatrical", "Theatrical")
E1080 = fv(3, "1080p", "extended", "Extended")
VERSIONS = [E1080, T1080, T4K]


def detail(files=None, variants=None, last_file=None, last_key=None, position=0):
    ud = {"position_seconds": position}
    if last_file is not None:
        ud["last_file_id"] = str(last_file)
    if last_key is not None:
        ud["last_edition_key"] = last_key
    return {"versions": files if files is not None else VERSIONS, "playback_variants": variants or [], "user_data": ud}


def pick(name, want, pinned="", edition=None, quality="2160p", **kw):
    return (name, "EditionT_pick", [detail(**kw), str(pinned) if pinned else "", edition, quality], None if want is None else str(want))


def cut(fid, key, resolution, hdr=False, size=1):
    return fv(fid, resolution, key, key, hdr, size)


class Selection(unittest.TestCase):
    def test_editions_and_history(self):
        unnamed = fv(5, "720p")
        check_cases(self, FILES, [
            pick("nothing played opens on the first listed cut", 3),
            pick("a picked edition keeps Auto inside it", 2, edition="theatrical"),
            pick("the last-played edition opens with its first allowed file", 3, last_file=3),
            pick("history picks the cut, server order picks the file", 2, last_file=1),
            pick("a gone last file: its edition key still names the cut", 3, last_file=99, last_key="extended"),
            pick("the edition key wins over the last file's edition", 2, last_file=3, last_key="theatrical"),
            pick("a key no edition has falls back to the last file", 3, last_file=3, last_key="imax"),
            pick("a present empty key names the unnamed edition", 5, last_file=3, last_key="", files=VERSIONS + [unnamed]),
            pick("a pin wins", 1, pinned=1),
            pick("a pin wins over a picked edition", 1, pinned=1, edition="extended"),
            pick("no versions: nothing", None, files=[]),
        ])

    def test_sources(self):
        check_cases(self, FILES, [
            ("server first", "EditionT_source", [detail(), "", None, "auto"], "server_first"),
            ("picked", "EditionT_source", [detail(), "", "extended", "auto"], "picked"),
            ("last edition", "EditionT_source", [detail(last_file=2, last_key="extended"), "", None, "auto"], "last_edition"),
            ("last file", "EditionT_source", [detail(last_file=3), "", None, "auto"], "last_file"),
            ("pinned", "EditionT_source", [detail(), "2", None, "auto"], "pinned"),
            ("no editions", "EditionT_source", [detail(files=[]), "", None, "auto"], "none"),
        ])

    def test_auto_keeps_server_order(self):
        sdr_big = fv(1, "1080p", size=9000)
        hdr_small = fv(2, "1080p", hdr=True, size=1000)
        sdr_small = fv(3, "1080p", size=1000)
        unknown = fv(1, None, size=9000)
        above = fv(2, "2160p")
        t720 = fv(4, "720p", "theatrical", "Theatrical")
        check_cases(self, FILES, [
            pick("HDR does not reorder files of one resolution", 1, files=[sdr_big, sdr_small, hdr_small]),
            pick("neither does file size", 3, files=[sdr_small, sdr_big]),
            pick("Auto with no cap plays the first listed file, not the highest", 1, quality="auto", files=[fv(1, "1080p"), fv(2, "2160p")]),
            pick("a cap skips files above it and keeps the order", 2, quality="1080p", files=[fv(1, "2160p"), fv(2, "1080p"), fv(3, "720p")]),
            pick("a file under the cap listed first plays before one at it", 3, quality="1080p", files=[fv(1, "2160p"), fv(3, "720p"), fv(2, "1080p")]),
            pick("an unknown resolution is a last resort (capped)", 2, files=[unknown, above], quality="1080p"),
            pick("an unknown resolution is a last resort (auto)", 2, files=[unknown, above], quality="auto"),
            pick("no resolution known: the first file", 1, files=[unknown, fv(3, "1440p")], quality="1080p"),
            pick("no file at the preference: the closest above", 4, edition="theatrical", quality="480p", files=VERSIONS + [t720]),
            pick("the closest above: the first listed of that resolution", 2, quality="1080p",
                 files=[fv(1, "4320p"), fv(2, "2160p"), fv(3, "2160p", hdr=True)]),
            pick("a preference naming no resolution reads as Auto", 1, quality="high", files=[fv(1, "2160p"), fv(2, "1080p")]),
            pick("an older compound preference keeps its resolution", 2, quality="1080p-high", files=[fv(1, "2160p"), fv(2, "1080p")]),
        ])

    def test_opening_edition(self):
        def variant(key, *files):
            return {"variant_id": key, "edition_key": key, "parts": [{"part_index": 1, "versions": list(files)}]}

        c1, c2 = cut(1, "extended", "2160p"), cut(2, "standard", "1080p")
        check_cases(self, FILES, [
            # The first edition in server order, whatever its name or quality (no name classes, no quality comparison).
            pick("a 2160p HDR extended cut listed first opens before a standard one", 1,
                 files=[cut(1, "extended", "2160p", hdr=True), cut(2, "standard", "1080p")]),
            pick("a 720p director's cut listed first opens before a 2160p theatrical", 1,
                 files=[cut(1, "directors_cut", "720p"), cut(2, "theatrical", "2160p", hdr=True)]),
            pick("the unnamed edition listed second waits", 1, files=[cut(1, "theatrical", "1080p"), fv(2, "1080p")]),
            pick("the first edition opens even when its Auto file is above the cap", 1, quality="1080p",
                 files=[cut(1, "imax", "2160p"), cut(2, "extended", "720p")]),
            pick("playback_variants give the order over the versions list", 2, files=[c1, c2],
                 variants=[variant("standard", c2), variant("extended", c1)]),
            pick("reversed playback_variants open the other cut", 1, files=[c1, c2],
                 variants=[variant("extended", c1), variant("standard", c2)]),
            pick("history still wins over server order", 2, last_file=2, files=[c1, c2]),
        ])

    def test_parts(self):
        single4k = fv(20, "2160p", "final_cut", "Final Cut")
        cd1 = fv(11, "1080p", "final_cut", "Final Cut", kind="multipart_movie", part=1)
        cd2 = fv(12, "1080p", "final_cut", "Final Cut", kind="multipart_movie", part=2)
        variants = [
            {"variant_id": "final_cut|single", "edition_key": "final_cut", "part_count": 1,
             "parts": [{"part_index": 1, "versions": [single4k]}]},
            {"variant_id": "final_cut|multipart", "edition_key": "final_cut", "part_count": 2,
             "parts": [{"part_index": 1, "versions": [cd1]}, {"part_index": 2, "versions": [cd2]}]},
        ]
        files = [cd1, cd2, single4k]
        p1 = fv(10, "1080p", kind="multipart_movie", part=1)
        p2 = fv(11, "1080p", kind="multipart_movie", part=2)
        std = [{"variant_id": "standard", "part_count": 2, "parts": [
            {"part_index": 1, "default_file_id": "10", "versions": [p1]}, {"part_index": 2, "default_file_id": "11", "versions": [p2]}]}]
        check_cases(self, FILES, [
            pick("last played the first CD: the cut's first listed file", 11, last_file=11, files=files, variants=variants),
            pick("stopped in CD2: Resume keeps that part", 12, last_file=12, position=600, files=files, variants=variants),
            ("Start Over plays CD1", "EditionT_firstPart", [files, "12"], "11"),
            ("one Edition row for the cut, offering both presentations' first parts", "EditionT_list", [files, variants],
             [{"id": "final_cut", "label": "Final Cut", "files": ["11", "20"], "fileIds": ["11", "12", "20"]}]),
            pick("resume stays on a later part", 11, last_file=11, position=600, files=[p1, p2], variants=std),
            pick("also with the unnamed edition picked", 11, last_file=11, position=600, edition="", files=[p1, p2], variants=std),
            pick("no history: part 1", 10, files=[p1, p2], variants=std),
            pick("Auto never starts on a later part, even listed first", 10, files=[p2, p1], variants=std),
            pick("without variants a later part is still recognised", 11, last_file=11, position=600, files=[p1, p2]),
            pick("without variants Auto starts at part 1 even when part 2 is better", 10,
                 files=[p1, fv(11, "2160p", kind="multipart_movie", part=2)]),
            pick("finished on the last part (position reset): a rewatch starts at part 1", 10, last_file=11, position=0, files=[p1, p2]),
        ])


class Editions(unittest.TestCase):
    def test_list(self):
        check_cases(self, FILES, [
            ("one edition per key in first-appearance order, labelled by raw name", "EditionT_list", [VERSIONS, []],
             [{"id": "extended", "label": "Extended", "files": ["3"], "fileIds": ["3"]},
              {"id": "theatrical", "label": "Theatrical", "files": ["2", "1"], "fileIds": ["1", "2"]}]),
            ("a key without a raw name reads as words; blank and missing keys are one unnamed edition", "EditionT_list",
             [[fv(1, "1080p", "directors_cut"), fv(2, "1080p", " "), fv(3, "720p"), fv(4, "720p", "imax")], []],
             [{"id": "directors_cut", "label": "Directors Cut", "files": ["1"], "fileIds": ["1"]},
              {"id": "", "label": "", "files": ["2", "3"], "fileIds": ["2", "3"]},
              {"id": "imax", "label": "IMAX", "files": ["4"], "fileIds": ["4"]}]),
            ("variants give the order and drop files no version lists", "EditionT_list",
             [VERSIONS, [{"variant_id": "t", "edition_key": "theatrical", "edition_raw": "Theatrical Cut", "parts": [
                 {"part_index": 1, "versions": [T4K, T1080]}]},
                 {"variant_id": "e", "edition_key": "extended", "parts": [{"part_index": 1, "versions": [E1080, fv(9, "720p")]}]}]],
             [{"id": "theatrical", "label": "Theatrical Cut", "files": ["2", "1"], "fileIds": ["1", "2"]},
              {"id": "extended", "label": "Extended", "files": ["3"], "fileIds": ["3", "9"]}]),
        ])

    def test_play_file_id(self):
        shown = fv(7, "1080p")
        check_cases(self, FILES, [
            ("a pin is sent", "Edition_playFileId", [shown, True, False, "7"], "7"),
            ("a file whose tracks were picked is sent", "Edition_playFileId", [shown, False, True, "7"], "7"),
            ("an Auto file that is not the last played is sent", "Edition_playFileId", [shown, False, False, "3"], "7"),
            ("the last-played Auto file is left to the player", "Edition_playFileId", [shown, False, False, "7"], ""),
            ("nothing shown, nothing sent", "Edition_playFileId", [None, True, True, "7"], ""),
        ])


class ResumePerEdition(unittest.TestCase):
    """Silo Android #1263 (DetailResume.kt): a saved position resumes only in the cut it was saved in."""

    def test_resume_seconds(self):
        f = "Edition_resumeSeconds"
        check_cases(self, FILES, [
            ("more than 30 s in", f, [{"position_seconds": 600, "duration_seconds": 3000}], 600),
            ("30 s or less", f, [{"position_seconds": 30, "duration_seconds": 3000}], 0),
            ("within 5 s of the end", f, [{"position_seconds": 2996, "duration_seconds": 3000}], 0),
            ("no duration known", f, [{"position_seconds": 600}], 600),
            ("no user data", f, [None], 0),
        ])

    def test_matches(self):
        f = "Edition_savedPositionMatches"
        theatrical = {"file_id": "70", "edition_key": "theatrical"}
        theatrical_4k = {"file_id": "71", "edition_key": "theatrical"}
        directors = {"file_id": "72", "edition_key": "directors_cut"}
        part1 = {"file_id": "80", "edition_key": "", "presentation_part_index": 1, "presentation_part_total": 2, "presentation_group_key": "g"}
        part2 = {"file_id": "81", "edition_key": "", "presentation_part_index": 2, "presentation_part_total": 2, "presentation_group_key": "g"}
        versions = [theatrical, theatrical_4k, directors, part1, part2]
        check_cases(self, FILES, [
            ("another encode of the same cut", f, [{"last_file_id": "70"}, theatrical_4k, versions], True),
            ("another cut", f, [{"last_file_id": "70"}, directors, versions], False),
            ("the saved key when the file is not listed", f, [{"last_file_id": "99", "last_edition_key": "directors_cut"}, directors, versions], True),
            ("the saved key names another cut", f, [{"last_edition_key": "theatrical"}, directors, versions], False),
            ("no clue keeps the position", f, [{}, directors, versions], True),
            ("another part has its own clock", f, [{"last_file_id": "80"}, part2, versions], False),
            ("no shown file yet", f, [{"last_file_id": "70"}, None, versions], True),
        ])

    def test_fraction(self):
        f = "Edition_resumeFraction"
        check_cases(self, FILES, [
            ("a quarter", f, [750, 3000], lambda v: abs(v - 0.25) < 1e-6),
            ("no duration", f, [750, None], -1),
        ])


if __name__ == "__main__":
    unittest.main()
