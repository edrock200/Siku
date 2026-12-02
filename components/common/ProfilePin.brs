' SPDX-License-Identifier: AGPL-3.0-or-later
' What a profile PIN check (POST /api/v2/profiles/{id}/verify-pin) answered. Silo's v2 contract
' (fixtures verify_profile_pin_ok / _wrong) says a wrong PIN is a 200 with `valid: false` and no
' profile_token; every 4xx is something else: 404 (the profile is gone), 422 (a malformed PIN), 403
' (a temporary password, `password_change_required`, or another refusal), 401 after ApiTask's one
' token refresh and retry (the session ended). Those show the server's problem text (Api_errorText,
' which Http.brs gives the temporary-password wording), never "That PIN didn't work". Pure: used by
' ProfileScreen, EditProfileScreen and NewProfileScreen; host-tested in tests/test_profile_pin.py.

' "accepted" (a profile token came back), "wrong" (200 without a token), "network" (no answer),
' "rate_limited" (429) or "problem" (any other answer).
function ProfilePin_outcome(resp as dynamic) as string
    if resp = invalid or Type(resp) <> "roAssociativeArray" then return "network"
    status = Int(Num_or(resp.status, 0))
    if status <= 0 then return "network"
    if status = 429 then return "rate_limited"
    if resp.ok = true and status >= 200 and status < 300 then
        d = resp.data
        if d <> invalid and Type(d) = "roAssociativeArray" and not Str_isEmpty(d.profile_token) then return "accepted"
        return "wrong"
    end if
    return "problem"
end function

' The PIN pad's error line for an answer that was not accepted ("" when it was).
function ProfilePin_errorText(resp as dynamic) as string
    o = ProfilePin_outcome(resp)
    if o = "accepted" then return ""
    if o = "wrong" then return Tx("That PIN didn't work. Try again.")
    if o = "rate_limited" then return Tx("Too many attempts. Wait a moment, then try again.")
    if o = "network" then return Tx("Network error. Please try again.")
    return Api_errorText(resp)
end function

' The console line's tail for a refused check: "outcome=problem status=404 code=not_found".
function ProfilePin_logText(resp as dynamic) as string
    status = 0
    code = ""
    if resp <> invalid and Type(resp) = "roAssociativeArray" then
        status = Int(Num_or(resp.status, 0))
        code = Api_errorCode(resp)
    end if
    out = "outcome=" + ProfilePin_outcome(resp) + " status=" + status.ToStr()
    if code <> "" then out = out + " code=" + code
    return out
end function
