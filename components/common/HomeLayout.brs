' SPDX-License-Identifier: AGPL-3.0-or-later
' Home rows saved on the server for the profile (Silo Android #664, ProfileHomeLayoutRepository /
' HomeSectionOverrides): GET /api/v2/profile/sections/settings?scope=home lists the profile's Home
' rows in its order, hidden ones included; GET /api/v2/profile/sections?scope=home lists its saved
' overrides; PUT /api/v2/profile/sections replaces them (only the listed rows' with
' `listed_ids` when GET /api/v2/profile/sections/flags says scoped_override_replace, else the whole
' page, so every other override goes back unchanged). The server then orders and hides
' /api/v2/home/sections for that profile on every device. Pure helpers; host tests
' tests/test_home_layout.py. HomeLayoutTask does the requests.
'
' A row: { id, title, title_key, title_args, hidden, is_custom, customized, position, config }.
' An edit: { order: invalid | [ids of every row, in the new order], hidden: { id: true|false } }.

' A JSON true (never "true" or 1).
function HomeLayout_bool(v as dynamic) as boolean
    if Type(v) = "roBoolean" or Type(v) = "Boolean" then return v
    return false
end function

' A JSON whole number, else invalid.
function HomeLayout_int(v as dynamic) as dynamic
    t = Type(v)
    if t = "roInt" or t = "Integer" or t = "roInteger" or t = "LongInteger" or t = "roLongInteger" then return Int(v)
    if t = "roFloat" or t = "Float" or t = "roDouble" or t = "Double" then
        if v = Int(v) then return Int(v)
    end if
    return invalid
end function

' Admin rows match by section id, rows the profile built by their override's id.
function HomeLayout_rowKey(row as object) as string
    if HomeLayout_bool(row.is_custom) then return "custom:" + Str_orEmpty(row.id)
    return "admin:" + Str_orEmpty(row.id)
end function

function HomeLayout_overrideKey(o as object) as string
    sid = Str_orEmpty(o.section_id)
    if sid <> "" then return "admin:" + sid
    id = Str_orEmpty(o.id)
    if id <> "" then return "custom:" + id
    return ""
end function

' The rows of a settings answer, or invalid when it has no item list or a row without an id or with
' one already listed (the editor moves and hides by id).
function HomeLayout_rows(data as dynamic) as dynamic
    if data = invalid or Type(data) <> "roAssociativeArray" then return invalid
    items = data.items
    if Type(items) <> "roArray" then return invalid
    seen = {}
    out = []
    for each r in items
        if Type(r) <> "roAssociativeArray" then return invalid
        id = Str_orEmpty(r.id)
        if id = "" or seen.DoesExist(id) then return invalid
        seen[id] = true
        row = { id: id, title: Str_orEmpty(r.title), title_key: r.title_key, title_args: r.title_args }
        row.hidden = HomeLayout_bool(r.hidden)
        row.is_custom = HomeLayout_bool(r.is_custom)
        row.customized = HomeLayout_bool(r.customized)
        p = HomeLayout_int(r.position)
        if p = invalid then p = 0
        row.position = p
        if Type(r.config) = "roAssociativeArray" then row.config = r.config
        out.Push(row)
    end for
    return out
end function

' The saved overrides of a GET /profile/sections answer, keeping only what the PUT accepts (the
' server refuses unknown members such as created_at), or invalid without an item list.
function HomeLayout_overrides(data as dynamic) as dynamic
    if data = invalid or Type(data) <> "roAssociativeArray" then return invalid
    items = data.items
    if Type(items) <> "roArray" then return invalid
    out = []
    for each r in items
        if Type(r) = "roAssociativeArray" then
            o = { id: Str_orEmpty(r.id), section_id: Str_orEmpty(r.section_id), hidden: HomeLayout_bool(r.hidden), removed: HomeLayout_bool(r.removed) }
            o.section_type = Str_orEmpty(r.section_type)
            o.title = Str_orEmpty(r.title)
            o.is_user_added = HomeLayout_bool(r.is_user_added)
            o.user_section_type = Str_orEmpty(r.user_section_type)
            o.user_title = Str_orEmpty(r.user_title)
            p = HomeLayout_int(r.position)
            if p <> invalid then o.position = p
            if Type(r.featured) = "roBoolean" or Type(r.featured) = "Boolean" then o.featured = r.featured
            n = HomeLayout_int(r.item_limit)
            if n <> invalid then o.item_limit = n
            if Type(r.config) = "roAssociativeArray" then o.config = r.config
            if Type(r.user_config) = "roAssociativeArray" then o.user_config = r.user_config
            out.Push(o)
        end if
    end for
    return out
end function

function HomeLayout_ids(rows as object) as object
    out = []
    for each r in rows
        out.Push(r.id)
    end for
    return out
end function

function HomeLayout_sameList(a as object, b as object) as boolean
    if a.Count() <> b.Count() then return false
    for i = 0 to a.Count() - 1
        if Str_orEmpty(a[i]) <> Str_orEmpty(b[i]) then return false
    end for
    return true
end function

' The rows an edit names (a set).
function HomeLayout_targets(edit as object) as object
    t = {}
    if Type(edit.order) = "roArray" then
        for each id in edit.order
            t[Str_orEmpty(id)] = true
        end for
    end if
    if Type(edit.hidden) = "roAssociativeArray" then
        for each id in edit.hidden
            t[id] = true
        end for
    end if
    return t
end function

' A later edit on top of an earlier one not yet saved: the later order wins, visibility merges.
function HomeLayout_followedBy(a as dynamic, b as object) as object
    if a = invalid then return b
    hidden = {}
    if Type(a.hidden) = "roAssociativeArray" then hidden.Append(a.hidden)
    if Type(b.hidden) = "roAssociativeArray" then hidden.Append(b.hidden)
    order = b.order
    if Type(order) <> "roArray" then order = a.order
    return { order: order, hidden: hidden }
end function

' Whether the server's rows already carry the edit (a save whose answer was lost may have landed).
' Rows the admin added meanwhile do not count against it.
function HomeLayout_editMatches(edit as object, rows as object) as boolean
    byId = {}
    for each r in rows
        byId[r.id] = r
    end for
    if Type(edit.hidden) = "roAssociativeArray" then
        for each id in edit.hidden
            if not byId.DoesExist(id) then return false
            if byId[id].hidden <> edit.hidden[id] then return false
        end for
    end if
    if Type(edit.order) = "roArray" then
        wanted = {}
        for each id in edit.order
            wanted[Str_orEmpty(id)] = true
        end for
        listed = []
        for each r in rows
            if wanted.DoesExist(r.id) then listed.Push(r.id)
        end for
        if not HomeLayout_sameList(listed, edit.order) then return false
    end if
    return true
end function

' The edit applied to the rows the server has now (`current`), given the rows it was made on
' (`edited`); invalid when the rows changed under it (a row gone or turned custom, another list),
' which needs the person to choose again. A move writes absolute positions.
function HomeLayout_applyEdit(edit as object, current as object, edited as object) as dynamic
    byId = {}
    for each r in current
        byId[r.id] = r
    end for
    orig = {}
    for each r in edited
        orig[r.id] = r
    end for
    targets = HomeLayout_targets(edit)
    for each id in targets
        if not byId.DoesExist(id) or not orig.DoesExist(id) then return invalid
        if byId[id].is_custom <> orig[id].is_custom then return invalid
    end for
    rows = []
    if Type(edit.order) = "roArray" then
        ids = HomeLayout_ids(current)
        if ids.Count() <> edit.order.Count() then return invalid
        if not HomeLayout_sameList(ids, edit.order) and not HomeLayout_sameList(ids, HomeLayout_ids(edited)) then return invalid
        for i = 0 to edit.order.Count() - 1
            r = AA_copy(byId[Str_orEmpty(edit.order[i])])
            r.position = i
            rows.Push(r)
        end for
    else
        for each r in current
            rows.Push(AA_copy(r))
        end for
    end if
    if Type(edit.hidden) = "roAssociativeArray" then
        for each r in rows
            if edit.hidden.DoesExist(r.id) then r.hidden = edit.hidden[r.id]
        end for
    end if
    return rows
end function

' The two reads are not atomic: false when the overrides and the rows disagree (a removed row, a
' visibility or position the rows do not show, a custom row without its override), so nothing is
' written over a change made elsewhere.
function HomeLayout_consistent(current as object, saved as object) as boolean
    byKey = {}
    for each o in saved
        k = HomeLayout_overrideKey(o)
        if k <> "" then byKey[k] = o
    end for
    for each r in current
        k = HomeLayout_rowKey(r)
        if byKey.DoesExist(k) then
            o = byKey[k]
            if o.removed then return false
            if o.hidden <> r.hidden then return false
            if o.DoesExist("position") and o.position <> r.position then return false
        else
            if r.hidden then return false
            if r.is_custom then return false
        end if
    end for
    return true
end function

' The overrides to PUT (Android's buildHomeSectionOverrides). A visibility change keeps the saved
' position; only a reorder writes positions; an untouched visible admin row needs no override; a
' custom row exists only as its saved override. A scoped save names only the edited rows; a full one
' sends every other saved override back first, so a listed row's override is the last for its section.
' newIds: { ids: [fresh ids], next: 0 }, used for rows without an override.
function HomeLayout_buildOverrides(rows as object, saved as object, targets as object, reorder as boolean, scoped as boolean, newIds as object) as object
    lastFor = {}
    for i = 0 to saved.Count() - 1
        k = HomeLayout_overrideKey(saved[i])
        if k <> "" then lastFor[k] = i
    end for
    matched = {}
    rowOverrides = []
    for i = 0 to rows.Count() - 1
        row = rows[i]
        if targets.DoesExist(row.id) then
            k = HomeLayout_rowKey(row)
            if lastFor.DoesExist(k) then
                idx = lastFor[k]
                matched[idx.ToStr()] = true
                o = AA_copy(saved[idx])
                if o.id = "" then o.id = HomeLayout_nextId(newIds)
                if reorder then o.position = i
                o.hidden = row.hidden
                rowOverrides.Push(o)
            else if row.is_custom then
                ' no recipe to write back
            else if reorder then
                rowOverrides.Push(HomeLayout_newOverride(HomeLayout_nextId(newIds), row.id, i, row.hidden))
            else if row.hidden then
                rowOverrides.Push(HomeLayout_newOverride(HomeLayout_nextId(newIds), row.id, invalid, true))
            end if
        end if
    end for
    if scoped then return rowOverrides
    out = []
    for i = 0 to saved.Count() - 1
        if not matched.DoesExist(i.ToStr()) then out.Push(saved[i])
    end for
    out.Append(rowOverrides)
    return out
end function

function HomeLayout_newOverride(id as string, sectionId as string, position as dynamic, hidden as boolean) as object
    o = { id: id, section_id: sectionId, hidden: hidden, removed: false, section_type: "", title: "", is_user_added: false, user_section_type: "", user_title: "" }
    if position <> invalid then o.position = position
    return o
end function

function HomeLayout_nextId(newIds as object) as string
    ids = Arr_or(newIds.ids)
    n = Int(Num_or(newIds.next, 0))
    newIds.next = n + 1
    if n < ids.Count() then return Str_orEmpty(ids[n])
    return "siku-" + n.ToStr()
end function

' This Roku's layout from before (prefs.homeLayouts, { hidden, order }) as an edit of the server's
' rows (Android's LegacyHomeLayout.edit): new and unknown rows keep their server slots, the known
' ones take the saved order among them; hidden rows the server lists stay hidden. order is invalid
' when it changes nothing.
function HomeLayout_legacyEdit(legacy as object, rows as object) as object
    ids = HomeLayout_ids(rows)
    known = {}
    for each id in ids
        known[id] = true
    end for
    order = []
    seen = {}
    for each id in Arr_or(legacy.order)
        s = Str_orEmpty(id)
        if known.DoesExist(s) and not seen.DoesExist(s) then
            seen[s] = true
            order.Push(s)
        end if
    end for
    merged = []
    n = 0
    for each id in ids
        if seen.DoesExist(id) then
            merged.Push(order[n])
            n = n + 1
        else
            merged.Push(id)
        end if
    end for
    hidden = {}
    for each id in Arr_or(legacy.hidden)
        s = Str_orEmpty(id)
        if known.DoesExist(s) then hidden[s] = true
    end for
    edit = { order: invalid, hidden: hidden }
    if not HomeLayout_sameList(merged, ids) then edit.order = merged
    return edit
end function

' Whether a profile already arranged its Home on the server (then a Roku's old layout is not imported).
function HomeLayout_configured(rows as object, saved as object) as boolean
    if saved.Count() > 0 then return true
    for each r in rows
        if r.customized or r.is_custom or r.hidden then return true
    end for
    return false
end function

' Whether the editor lists a row (Android TV's tvHomeRowFilter): not a row of a reading library
' (ebooks, comics, manga; a TV has no reader) by its media scope or every library it reads from.
' libTypes: { "<library id>": type } from /user/libraries; unknown libraries count as shown.
function HomeLayout_eligible(row as object, libTypes as object) as boolean
    cfg = row.config
    if Type(cfg) <> "roAssociativeArray" then return true
    if cfg.media_scope <> invalid and not HomeLayout_typeShown(cfg.media_scope) then return false
    ids = []
    for each k in ["filter_library_id", "generated_library_id"]
        v = HomeLayout_int(cfg[k])
        if v <> invalid then ids.Push(v.ToStr())
    end for
    if Type(cfg.filter_library_ids) = "roArray" then
        for each v in cfg.filter_library_ids
            n = HomeLayout_int(v)
            if n <> invalid then ids.Push(n.ToStr())
        end for
    end if
    if ids.Count() = 0 then return true
    for each id in ids
        if not libTypes.DoesExist(id) then return true
        if HomeLayout_typeShown(libTypes[id]) then return true
    end for
    return false
end function

' Whether a TV shows a library or media scope of this type: never a reading one (Android TV's
' isTvHiddenMediaType; the same list as CollRows_libraryTypeShown).
function HomeLayout_typeShown(libType as dynamic) as boolean
    t = LCase(Str_orEmpty(libType).Trim())
    hidden = { ebook: true, ebooks: true, book: true, books: true, comic: true, comics: true, manga: true, reading: true }
    return not hidden.DoesExist(t)
end function

' Same rows, order and visibility (display text aside).
function HomeLayout_sameLayout(a as object, b as object) as boolean
    if a.Count() <> b.Count() then return false
    for i = 0 to a.Count() - 1
        if HomeLayout_rowKey(a[i]) <> HomeLayout_rowKey(b[i]) or a[i].hidden <> b[i].hidden then return false
    end for
    return true
end function
