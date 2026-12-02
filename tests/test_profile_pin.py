# SPDX-License-Identifier: AGPL-3.0-or-later
"""ProfilePin: only a 200 without a profile token is a wrong PIN (Silo's v2 fixture verify_profile_pin_wrong);
a 404, 422, 403 (password_change_required or another refusal) or a 401 left after the token refresh shows the
server's problem text through Api_errorText, never "That PIN didn't work"."""
import unittest

from brs import check_cases

FILES = ["components/common/ProfilePin.brs", "components/common/Api.brs", "components/common/PasswordChange.brs",
         "components/common/Utils.brs"]
WRONG = "That PIN didn't work. Try again."


def ok(data):
    return {"ok": True, "status": 200, "data": data}


def problem(status, code, title, shown=""):
    return {"ok": False, "status": status, "data": None, "error": {"code": code, "title": title, "detail": title, "shown": shown}}


GONE = problem(404, "not_found", "Not found")
INVALID = problem(422, "validation_failed", "Validation failed")
TEMP = problem(403, "password_change_required",
               "An admin set a temporary password for this account. Set a new one in the Silo mobile app or on the website, then sign in again.")
AUTH = problem(401, "authentication_required", "Authentication required")


class ProfilePin(unittest.TestCase):
    def test_outcome(self):
        c = "ProfilePin_outcome"
        check_cases(self, FILES, [
            ("a token: accepted", c, [ok({"valid": True, "profile_token": "pvt", "expires_at": "x"})], "accepted"),
            ("200 valid false: wrong (the contract's fixture)", c, [ok({"valid": False, "expires_at": None})], "wrong"),
            ("200 without a body: wrong", c, [ok(None)], "wrong"),
            ("404: a problem", c, [GONE], "problem"),
            ("422: a problem", c, [INVALID], "problem"),
            ("403 temporary password: a problem", c, [TEMP], "problem"),
            ("401 after the refresh: a problem", c, [AUTH], "problem"),
            ("429", c, [problem(429, "rate_limited", "Too many requests")], "rate_limited"),
            ("no answer", c, [{"ok": False, "status": 0, "error": {"code": "network", "title": "x"}}], "network"),
            ("500: a problem", c, [problem(500, "", "Something went wrong (500)")], "problem"),
        ])

    def test_text(self):
        c = "ProfilePin_errorText"
        check_cases(self, FILES, [
            ("wrong PIN", c, [ok({"valid": False})], WRONG),
            ("accepted: nothing", c, [ok({"profile_token": "pvt"})], ""),
            ("404 shows the server's title", c, [GONE], "Not found"),
            ("422 shows the server's title", c, [INVALID], "Validation failed"),
            ("the temporary password keeps its own wording", c, [TEMP], TEMP["error"]["title"]),
            ("401 is not a wrong PIN", c, [AUTH], "Authentication required"),
            ("a translated problem is shown first", c, [problem(404, "not_found", "Not found", "Nicht gefunden")], "Nicht gefunden"),
            ("too many attempts", c, [problem(429, "rate_limited", "x")], "Too many attempts. Wait a moment, then try again."),
            ("no answer", c, [{"ok": False, "status": 0, "error": {"code": "network", "title": "x"}}], "Network error. Please try again."),
        ])
        check_cases(self, FILES, [
            ("log line", "ProfilePin_logText", [GONE], "outcome=problem status=404 code=not_found"),
            ("log line, wrong PIN", "ProfilePin_logText", [ok({"valid": False})], "outcome=wrong status=200"),
        ])


if __name__ == "__main__":
    unittest.main()
