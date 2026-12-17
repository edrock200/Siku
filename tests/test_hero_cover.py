# SPDX-License-Identifier: AGPL-3.0-or-later
"""The Home hero frames a card's poster whole when the card has no backdrop (Silo Android #968)."""
import unittest

from brs import check_cases

FILES = ["components/common/Utils.brs", "components/common/Content.brs"]


class HeroCover(unittest.TestCase):
    def test_aspect(self):
        f = "Content_heroCoverAspect"
        check_cases(self, FILES, [
            ("an audiobook without a backdrop: square", f, [{"type": "audiobook"}, "", "p.jpg"], 1.0),
            ("a movie without a backdrop: 2:3", f, [{"type": "movie"}, "", "p.jpg"], lambda v: abs(v - 2 / 3) < 1e-6),
            ("a backdrop wins", f, [{"type": "audiobook"}, "b.jpg", "p.jpg"], 0),
            ("no poster", f, [{"type": "movie"}, "", ""], 0),
            ("an episode", f, [{"type": "episode"}, "", "p.jpg"], 0),
            ("a still flagged as one", f, [{"type": "movie", "poster_is_episode_still": True}, "", "p.jpg"], 0),
        ])


if __name__ == "__main__":
    unittest.main()
