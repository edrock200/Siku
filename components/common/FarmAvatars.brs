' FarmAvatars: Silo's farm profile pictures (Silo Android #1204 / #1225, FarmAvatars.kt and
' AvatarCatalog.kt; silo-roku #154 / #170, source/onboarding/createProfile.bs). A server that lists
' `farm_avatars_supported: true` on GET /api/v2/profiles hosts each picture at <server base>/
' profile-avatars/<id>.png (the base includes any deployment prefix, as API requests do) and takes
' `avatar: "preset:<id>"` on POST and PATCH /api/v2/profiles. GET /api/v2/profiles/avatar-catalog
' (account auth, `locale` = the applied language) lists the categories and pictures in the server's
' order with translated labels; an unavailable, empty or malformed catalog falls back to the
' bundled 40 (FarmAv_bundled). Picture ids are full ids ("farm-cow"). Pure helpers (host tests:
' tests/test_farm_avatars.py); the bundled labels are in FarmAvatarPicker.brs (FarmPick_label).
' SPDX-License-Identifier: AGPL-3.0-or-later

' The bundled categories, in the order Silo's TV clients show them (silo-server docs/images-api.md):
' [{ id, label: "" (the picker translates it), items: [{ id: "farm-<name>", label: "" }] }].
function FarmAv_bundled() as object
    src = [
        { id: "animals", items: ["cow", "hen", "pig", "sheep", "horse", "sheepdog", "cat", "duck", "goat", "donkey", "rabbit", "alpaca"] }
        { id: "farmers", items: ["bea", "otis", "june", "kit", "dev", "rosa", "max", "malik", "hana", "samir", "lou", "amina", "tala", "luis", "mei", "arun"] }
        { id: "harvest", items: ["corn", "pumpkin", "apple", "carrot"] }
        { id: "buildings", items: ["barn", "silo", "windmill", "farmhouse"] }
        { id: "machines", items: ["tractor", "harvester", "pickup", "loader"] }
    ]
    out = []
    for each c in src
        items = []
        for each n in c.items
            items.Push({ id: "farm-" + n, label: "" })
        end for
        out.Push({ id: c.id, label: "", items: items })
    end for
    return out
end function

' Whether the profile list says the server hosts the farm pictures (a JSON true only).
function FarmAv_supported(data as dynamic) as boolean
    if Type(data) <> "roAssociativeArray" then return false
    v = data.farm_avatars_supported
    t = Type(v)
    if t = "Boolean" or t = "roBoolean" then return v
    return false
end function

function FarmAv_str(v as dynamic) as string
    t = Type(v)
    if t = "String" or t = "roString" then return v
    return ""
end function

' A farm picture id: "farm-" then lower-case letters and digits in hyphen-separated parts
' (AvatarCatalog.kt farmId, farm-[a-z0-9]+(?:-[a-z0-9]+)*).
function FarmAv_isFarmId(id as dynamic) as boolean
    s = FarmAv_str(id)
    if Left(s, 5) <> "farm-" or Len(s) < 6 then return false
    prevHyphen = true
    for i = 6 to Len(s)
        ch = Mid(s, i, 1)
        if ch = "-" then
            if prevHyphen then return false
            prevHyphen = true
        else if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") then
            prevHyphen = false
        else
            return false
        end if
    end for
    return not prevHyphen
end function

' The picker's categories from the catalog answer, in the server's order: a category needs an id,
' a label and at least one picture; a picture needs a label, a farm id and the url
' /profile-avatars/<id>.png, and appears once across the catalog (AvatarCatalog.pickerCategories).
' [] when nothing usable is left (the caller falls back to FarmAv_bundled).
function FarmAv_fromCatalog(data as dynamic) as object
    out = []
    if Type(data) <> "roAssociativeArray" then return out
    seen = {}
    for each c in Arr_or(data.categories)
        if Type(c) = "roAssociativeArray" then
            cid = FarmAv_str(c.id).Trim()
            clabel = FarmAv_str(c.label).Trim()
            items = []
            for each p in Arr_or(c.presets)
                if Type(p) = "roAssociativeArray" then
                    pid = FarmAv_str(p.id)
                    plabel = FarmAv_str(p.label).Trim()
                    if plabel <> "" and FarmAv_isFarmId(pid) and FarmAv_str(p.url) = "/profile-avatars/" + pid + ".png" and not seen.DoesExist(pid) then
                        seen[pid] = true
                        items.Push({ id: pid, label: plabel })
                    end if
                end if
            end for
            if cid <> "" and clabel <> "" and items.Count() > 0 then out.Push({ id: cid, label: clabel, items: items })
        end if
    end for
    return out
end function

function FarmAv_ref(id as string) as string
    if id = "" then return ""
    return "preset:" + id
end function

' The picture id of a stored avatar ref ("preset:farm-cow" -> "farm-cow"), or "" when it is not a
' farm picture (an upload, an older preset, an emoji, nothing). A newer preset the picker does not
' list still counts.
function FarmAv_idOf(ref as dynamic) as string
    s = FarmAv_str(ref)
    if Left(s, 7) <> "preset:" then return ""
    id = Mid(s, 8)
    if FarmAv_isFarmId(id) then return id
    return ""
end function

' The category of `cats` that lists a stored ref (its index), else the first.
function FarmAv_categoryIndexFor(cats as dynamic, ref as dynamic) as integer
    id = FarmAv_idOf(ref)
    if id = "" then return 0
    list = Arr_or(cats)
    for i = 0 to list.Count() - 1
        for each it in Arr_or(list[i].items)
            if it.id = id then return i
        end for
    end for
    return 0
end function

' A picture's address: the server base (with its path prefix) + /profile-avatars/<id>.png.
function FarmAv_url(serverUrl as dynamic, id as string) as string
    base = FarmAv_str(serverUrl)
    if base = "" or not FarmAv_isFarmId(id) then return ""
    while Right(base, 1) = "/"
        base = Left(base, Len(base) - 1)
    end while
    return base + "/profile-avatars/" + id + ".png"
end function

' OK on a picture: picks it, or clears the choice when it was already picked (Android TV, silo-roku).
function FarmAv_toggle(selectedRef as string, id as string) as string
    ref = FarmAv_ref(id)
    if selectedRef = ref then return ""
    return ref
end function

' What an edit sends as `avatar`: invalid (leave it out) when the choice did not change, else the
' new ref ("" clears the picture), as TvEditProfileViewModel does.
function FarmAv_editValue(originalRef as dynamic, selectedRef as string) as dynamic
    if selectedRef = FarmAv_str(originalRef) then return invalid
    return selectedRef
end function

' The first picture index shown in a strip of `visible` cells so `focus` stays in view, moving the
' window only as far as needed from `first`.
function FarmAv_windowStart(first as integer, focus as integer, count as integer, visible as integer) as integer
    if count <= visible then return 0
    s = first
    if focus < s then s = focus
    if focus > s + visible - 1 then s = focus - visible + 1
    if s < 0 then s = 0
    if s > count - visible then s = count - visible
    return s
end function

' The catalog request's path for the applied language tag.
function FarmAv_catalogPath(tag as string) as string
    return "/api/v2/profiles/avatar-catalog?locale=" + tag
end function
