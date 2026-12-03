# SPDX-License-Identifier: AGPL-3.0-or-later
"""Library-scoped title pages (LibraryScope.brs; silo-server catalog.scope_versions_to_library and #5758,
adapted from silo-roku 1c47941 / bc1f5b9 and Silo Android TV 801955b20): which library a title opens in
from a Home row, a library page and an Explore all page, the detail page's scope from its params, and the
Version menu's files: only the library's files that can start, every file when none of them can."""
import unittest

from brs import check_cases

FILES = ["components/common/LibraryScope.brs", "components/common/Utils.brs"]


def v(fid, part=None):
    out = {"file_id": str(fid), "resolution": "1080p"}
    if part is not None:
        out["presentation_kind"] = "multipart_movie"
        out["presentation_part_index"] = part
    return out


def detail(*files, cid="movie:x", variants=None):
    d = {"content_id": cid, "versions": list(files), "title": "X"}
    if variants is not None:
        d["playback_variants"] = variants
    return d


def ids(want):
    return lambda d: [x["file_id"] for x in d["versions"]] == [str(w) for w in want]


class RowLibrary(unittest.TestCase):
    def test_cases(self):
        c = "LibScope_rowLibrary"
        check_cases(self, FILES, [
            ("a Home row filtered to one library opens in it", c, [{"id": "r", "library_id": "4"}, ""], "4"),
            ("a numeric library id reads as text", c, [{"id": "r", "library_id": 4}, ""], "4"),
            ("Continue Watching naming a library opens in it", c,
             [{"id": "continue_watching", "section_type": "continue_watching", "library_id": "2"}, ""], "2"),
            ("a Home row over several libraries or none opens without one", c, [{"id": "r"}, ""], ""),
            ("a library page's row opens in the page's library", c, [{"id": "recommended"}, "12"], "12"),
            ("even when the section names another", c, [{"id": "r", "library_id": "9"}, "12"], "12"),
            ("a library page's collection row opens in none", c,
             [{"id": "heists", "section_type": "collection", "library_id": "12"}, "12"], ""),
            ("no section", c, [None, ""], ""),
        ])


class LibraryPage(unittest.TestCase):
    def test_cases(self):
        c = "LibScope_libraryPage"

        def want(lib, origin):
            return {"libraryId": lib, "origin": origin}

        check_cases(self, FILES, [
            ("Browse opens titles in the library", c, ["browse", "", "1", "", ""], want("1", "library")),
            ("A-Z too", c, ["alphabet", "", "1", "", ""], want("1", "library")),
            ("Genres too", c, ["genres", "", "1", "", ""], want("1", "library")),
            ("a library row's Explore all page", c, ["section", "", "1", "library", "recently_added"], want("1", "row_page")),
            ("a library's collection row page opens in none", c, ["section", "", "1", "library", "collection"], want("", "")),
            ("Home's row page opens in none", c, ["section", "", "", "home", "recently_added"], want("", "")),
            ("Home's row page with a stray library id still none", c, ["section", "", "1", "home", ""], want("", "")),
            ("a collection page opens in none", c, ["collection", "", "1", "", ""], want("", "")),
            ("a collection drilled in the Collections grid", c, ["collections", "collection", "1", "", ""], want("", "")),
            ("Favorites", c, ["favorites", "", "", "", ""], want("", "")),
            ("Watchlist", c, ["watchlist", "", "", "", ""], want("", "")),
            ("History", c, ["history", "", "", "", ""], want("", "")),
            ("a person's titles", c, ["person", "", "1", "", ""], want("", "")),
            ("no library", c, ["browse", "", "", "", ""], want("", "")),
        ])


class DetailScope(unittest.TestCase):
    def test_cases(self):
        c = "LibScope_detail"
        check_cases(self, FILES, [
            ("opened from a scoped Home row", c, [{"itemId": "movie:x", "libraryId": "1", "scopeFrom": "home_row"}],
             {"libraryId": "1", "origin": "home_row"}),
            ("a box set's libraryId alone scopes nothing", c, [{"itemId": "movie:x", "libraryId": "1"}],
             {"libraryId": "", "origin": ""}),
            ("no library", c, [{"itemId": "movie:x", "scopeFrom": "home_row"}], {"libraryId": "", "origin": ""}),
            ("no params", c, [None], {"libraryId": "", "origin": ""}),
            ("the query gains library_id", "LibScope_query", [{"image_size": "large"}, "3"], {"image_size": "large", "library_id": "3"}),
            ("an unscoped query is unchanged", "LibScope_query", [{"image_size": "large"}, ""], {"image_size": "large"}),
            ("the console line", "LibScope_logLine", [{"libraryId": "1", "origin": "home_row"}, "Movie"],
             "[siku-detail] detail scope library=1 from=home_row type=movie"),
            ("the console line without a scope", "LibScope_logLine", [{"libraryId": "", "origin": ""}, "series"],
             "[siku-detail] detail scope library=none from=elsewhere type=series"),
        ])


class Versions(unittest.TestCase):
    def test_filter(self):
        c = "LibScope_filterVersions"
        check_cases(self, FILES, [
            ("only the library's files", c, [detail(v(44), v(42)), ["42"]], ids([42])),
            ("the rest of the detail stays", c, [detail(v(44), v(42)), ["42"]],
             lambda d: d["content_id"] == "movie:x" and d["title"] == "X"),
            ("several of them, in the detail's order", c, [detail(v(1), v(2), v(3)), ["3", "1"]], ids([1, 3])),
            ("no file listed: every file", c, [detail(v(44), v(42)), []], ids([44, 42])),
            ("none of the listed files is in the detail: every file", c, [detail(v(44), v(42)), ["9"]], ids([44, 42])),
            ("only a later part listed: every file", c, [detail(v(1, 1), v(2, 2), v(3)), ["2"]], ids([1, 2, 3])),
            ("a first part listed keeps its later part too when listed", c, [detail(v(1, 1), v(2, 2), v(3)), ["1", "2"]], ids([1, 2])),
            ("no detail", c, [None, ["1"]], None),
        ])

    def test_file_ids(self):
        c = "LibScope_fileIds"
        check_cases(self, FILES, [
            ("an episode list entry's files", c, [{"files": [{"file_id": "1011"}, {"file_id": 91011}]}], ["1011", "91011"]),
            ("versions when it has no files", c, [{"versions": [{"file_id": "42"}, {"resolution": "1080p"}]}], ["42"]),
            ("nothing", c, [{"content_id": "episode:x"}], []),
            ("no entry", c, [None], []),
        ])

    def test_wide(self):
        c = "LibScope_withWideVersions"
        wide = detail(v(44), v(42), variants=[{"edition_key": ""}])
        check_cases(self, FILES, [
            ("a scoped read listing no file to start takes every file", c, [detail(), wide],
             lambda d: ids([44, 42])(d) and d["playback_variants"] == [{"edition_key": ""}] and d["title"] == "X"),
            ("only a later part counts as none", c, [detail(v(2, 2)), wide], ids([44, 42])),
            ("a scoped read with a file keeps its own", c, [detail(v(42)), wide], ids([42])),
            ("not read yet", c, [detail(), None], ids([])),
            ("another title's read is ignored", c, [detail(), detail(v(44), cid="movie:y")], ids([])),
            ("an unscoped read with nothing to start either", c, [detail(), detail()], ids([])),
        ])


if __name__ == "__main__":
    unittest.main()
