' SPDX-License-Identifier: AGPL-3.0-or-later
' Reads and saves the profile's Home rows on the server (Silo Android #664,
' ProfileHomeLayoutRepository; the rules are in HomeLayout.brs). Every call is pinned to the profile
' of the request and stops when the session's profile changed. The PUT is sent once (a lost answer
' may still have landed: the save reads the rows back instead of sending it again).

sub init()
    m.top.functionName = "runHomeLayout"
end sub

sub runHomeLayout()
    req = m.top.request
    if req = invalid then req = {}
    m.profileId = Str_orEmpty(req.profileId)
    op = Str_orEmpty(req.op)
    if op = "save" then
        res = Hl_save(req)
    else if op = "migrate" then
        res = Hl_migrate(req)
    else
        res = Hl_load(req)
    end if
    res.op = op
    res.seq = req.seq
    m.top.result = res
end sub

' ---------- Requests ----------

function Hl_owned() as boolean
    s = m.global.session
    return s <> invalid and m.profileId <> "" and Str_orEmpty(s.profileId) = m.profileId
end function

function Hl_headers(session as object) as object
    headers = Http_deviceHeaders(session)
    headers["Authorization"] = "Bearer " + Str_orEmpty(session.accessToken)
    headers["X-Profile-Id"] = Str_orEmpty(session.profileId)
    if not Str_isEmpty(session.profileToken) then headers["X-Profile-Token"] = session.profileToken
    return headers
end function

' One call for the request's profile; a 401 refreshes the token and asks once more (the server
' refused it, so nothing was applied).
function Hl_call(method as string, path as string, body as dynamic) as object
    if not Hl_owned() then return { status: 0, code: "identity_changed" }
    session = m.global.session
    url = Str_orEmpty(session.serverUrl) + path
    r = Http_send(method, url, Hl_headers(session), body, 15)
    if r.status = 401 and Auth_refresh(Str_orEmpty(session.accessToken)) and Hl_owned() then
        r = Http_send(method, url, Hl_headers(m.global.session), body, 15)
    end if
    if r.code = invalid then
        r.code = ""
        if Type(r.error) = "roAssociativeArray" then r.code = Str_orEmpty(r.error.code)
    end if
    return r
end function

function Hl_fail(r as object) as object
    return { ok: false, status: Int(Num_or(r.status, 0)), code: Str_orEmpty(r.code) }
end function

' GET /profile/sections/flags: whether a save may name only its rows. A 404 is an older server
' without the flag (it needs the whole page); any other failure stops the load, so a save is never
' widened to the whole page by a read that merely failed.
function Hl_scoped() as object
    r = Hl_call("GET", "/api/v2/profile/sections/flags", invalid)
    if r.status = 404 then return { ok: true, scoped: false }
    if r.status <> 200 or Type(r.data) <> "roAssociativeArray" then return Hl_fail(r)
    return { ok: true, scoped: HomeLayout_bool(r.data.scoped_override_replace) }
end function

function Hl_rows() as object
    r = Hl_call("GET", "/api/v2/profile/sections/settings?scope=home", invalid)
    if r.status <> 200 then return Hl_fail(r)
    rows = HomeLayout_rows(r.data)
    if rows = invalid then return { ok: false, status: 200, code: "unreadable" }
    return { ok: true, rows: rows }
end function

function Hl_saved() as object
    r = Hl_call("GET", "/api/v2/profile/sections?scope=home", invalid)
    if r.status <> 200 then return Hl_fail(r)
    saved = HomeLayout_overrides(r.data)
    if saved = invalid then return { ok: false, status: 200, code: "unreadable" }
    return { ok: true, saved: saved }
end function

' Library types by id, for HomeLayout_eligible; {} when the list cannot be read (every row shows).
function Hl_libTypes() as object
    out = {}
    r = Hl_call("GET", "/api/v2/user/libraries", invalid)
    if r.status <> 200 or Type(r.data) <> "roAssociativeArray" then return out
    for each lib in Arr_or(r.data.items)
        if Type(lib) = "roAssociativeArray" then
            id = HomeLayout_int(lib.id)
            key = Str_orEmpty(lib.id)
            if id <> invalid then key = id.ToStr()
            if key <> "" then out[key] = Str_orEmpty(lib.type)
        end if
    end for
    return out
end function

' ---------- Operations ----------

function Hl_load(req as object) as object
    retire = false
    if Type(req.legacy) = "roAssociativeArray" then retire = Hl_migrate(req).retire
    flags = Hl_scoped()
    if not flags.ok then return flags
    rows = Hl_rows()
    if not rows.ok then return rows
    return { ok: true, rows: rows.rows, scoped: flags.scoped, libTypes: Hl_libTypes(), retire: retire }
end function

' This Roku's layout from before the server kept it, imported once for a profile that never arranged
' its Home on the server; retire: the local copy can go (imported, or the server already has one).
function Hl_migrate(req as object) as object
    legacy = req.legacy
    if Type(legacy) <> "roAssociativeArray" then return { ok: true, retire: false }
    flags = Hl_scoped()
    if not flags.ok then return { ok: false, retire: false, status: flags.status }
    rows = Hl_rows()
    if not rows.ok then return { ok: false, retire: false, status: rows.status }
    edit = HomeLayout_legacyEdit(legacy, rows.rows)
    if HomeLayout_targets(edit).Count() = 0 then
        Diag_log("[siku-home] home rows: the local layout matched nothing on the server; dropped")
        return { ok: true, retire: true, changed: false }
    end if
    save = Hl_saveRows({ rows: rows.rows, scoped: flags.scoped, edit: edit }, true)
    if save.ok then
        Diag_log("[siku-home] home rows: this Roku's layout imported to the profile on the server")
        return { ok: true, retire: true, changed: true }
    end if
    if save.code = "already_configured" then
        Diag_log("[siku-home] home rows: the profile already has a layout on the server; this Roku's is dropped")
        return { ok: true, retire: true, changed: false }
    end if
    Diag_log(Diag_join(["[siku-home] home rows: import failed status=", save.status, " code=", save.code, "; trying again later"]))
    return { ok: false, retire: false, status: save.status }
end function

function Hl_save(req as object) as object
    res = Hl_saveRows(req, false)
    if res.ok then return res
    ' A save whose answer was lost may have landed, or the rows changed elsewhere: show what the
    ' server has now (the editor keeps its rows when this fails too).
    back = Hl_rows()
    if back.ok then
        res.readBack = back.rows
        if Type(req.edit) = "roAssociativeArray" and HomeLayout_bool(res.putAttempted) and HomeLayout_editMatches(req.edit, back.rows) then
            Diag_log("[siku-settings] home rows save answer lost, but the server has the change")
            return { ok: true, rows: back.rows, putAttempted: true, status: 204, code: "" }
        end if
    end if
    return res
end function

function Hl_saveRows(req as object, importing as boolean) as object
    edited = Arr_or(req.rows)
    edit = req.edit
    if Type(edit) <> "roAssociativeArray" then return { ok: false, status: 0, code: "no_edit", putAttempted: false }
    cur = Hl_rows()
    if not cur.ok then
        cur.putAttempted = false
        return cur
    end if
    sv = Hl_saved()
    if not sv.ok then
        sv.putAttempted = false
        return sv
    end if
    if importing and HomeLayout_configured(cur.rows, sv.saved) then return { ok: false, status: 0, code: "already_configured", putAttempted: false }
    if importing then edited = cur.rows
    rows = HomeLayout_applyEdit(edit, cur.rows, edited)
    if rows = invalid or not HomeLayout_consistent(cur.rows, sv.saved) then return { ok: false, status: 0, code: "layout_changed", putAttempted: false }
    targets = HomeLayout_targets(edit)
    scoped = HomeLayout_bool(req.scoped)
    reorder = Type(edit.order) = "roArray"
    di = CreateObject("roDeviceInfo")
    fresh = []
    for i = 0 to rows.Count()
        fresh.Push(LCase(di.GetRandomUUID()))
    end for
    overrides = HomeLayout_buildOverrides(rows, sv.saved, targets, reorder, scoped, { ids: fresh, next: 0 })
    body = { overrides: overrides }
    if scoped then
        listed = []
        for each id in targets
            listed.Push(id)
        end for
        body.listed_ids = listed
    end if
    put = Hl_call("PUT", "/api/v2/profile/sections?scope=home", body)
    yn = { "true": "yes", "false": "no" }
    Diag_log(Diag_join(["[siku-settings] home rows save status=", put.status, " scoped=", yn[LCase(scoped.ToStr())], " overrides=", overrides.Count(), " reorder=", yn[LCase(reorder.ToStr())]]))
    if put.status < 200 or put.status >= 300 then
        f = Hl_fail(put)
        f.putAttempted = put.status <> 0 or put.code <> "identity_changed"
        return f
    end if
    ' The server puts replaced custom rows after untouched ones, so tied positions can move on a hide:
    ' the rows it now has are the confirmed ones.
    confirmed = rows
    if not reorder then
        again = Hl_rows()
        if again.ok then confirmed = again.rows
    end if
    return { ok: true, rows: confirmed, putAttempted: true, status: put.status, code: "" }
end function
