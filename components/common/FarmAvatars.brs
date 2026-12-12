' FarmAvatars: Silo's farm profile pictures (Silo Android #1204, FarmAvatars.kt; silo-roku #154,
' source/onboarding/createProfile.bs). A server that lists `farm_avatars_supported: true` on
' GET /api/v2/profiles hosts each picture at <server base>/profile-avatars/farm-<id>.png (the base
' includes any deployment prefix, as API requests do) and takes `avatar: "preset:farm-<id>"` on
' POST and PATCH /api/v2/profiles. Pure helpers (host tests: tests/test_farm_avatars.py); the
' names a screen reader says are in FarmAvatarPicker.brs (FarmPick_label), translated from Silo's
' catalog.
' SPDX-License-Identifier: AGPL-3.0-or-later

' The categories and their pictures, in the order Silo's TV clients show them
' (silo-server docs/images-api.md).
function FarmAv_categories() as object
    return [
        { id: "animals", items: ["cow", "hen", "pig", "sheep", "horse", "sheepdog", "cat", "duck", "goat", "donkey", "rabbit", "alpaca"] }
        { id: "farmers", items: ["bea", "otis", "june", "kit", "dev", "rosa", "max", "malik", "hana", "samir", "lou", "amina", "tala", "luis", "mei", "arun"] }
        { id: "harvest", items: ["corn", "pumpkin", "apple", "carrot"] }
        { id: "buildings", items: ["barn", "silo", "windmill", "farmhouse"] }
        { id: "machines", items: ["tractor", "harvester", "pickup", "loader"] }
    ]
end function

' Whether the profile list says the server hosts the farm pictures (a JSON true only).
function FarmAv_supported(data as dynamic) as boolean
    if Type(data) <> "roAssociativeArray" then return false
    v = data.farm_avatars_supported
    t = Type(v)
    if t = "Boolean" or t = "roBoolean" then return v
    return false
end function

function FarmAv_ref(id as string) as string
    if id = "" then return ""
    return "preset:farm-" + id
end function

' The picture id of a stored avatar ref, or "" when it is not one of the farm pictures (an upload,
' an older preset, an emoji, nothing).
function FarmAv_idOf(ref as dynamic) as string
    t = Type(ref)
    if t <> "String" and t <> "roString" then return ""
    prefix = "preset:farm-"
    if Left(ref, Len(prefix)) <> prefix then return ""
    id = Mid(ref, Len(prefix) + 1)
    for each c in FarmAv_categories()
        for each it in c.items
            if it = id then return id
        end for
    end for
    return ""
end function

' The category a stored ref belongs to (its index), else the first.
function FarmAv_categoryIndexFor(ref as dynamic) as integer
    id = FarmAv_idOf(ref)
    if id = "" then return 0
    cats = FarmAv_categories()
    for i = 0 to cats.Count() - 1
        for each it in cats[i].items
            if it = id then return i
        end for
    end for
    return 0
end function

' A picture's address: the server base (with its path prefix) + /profile-avatars/farm-<id>.png.
function FarmAv_url(serverUrl as dynamic, id as string) as string
    base = ""
    t = Type(serverUrl)
    if t = "String" or t = "roString" then base = serverUrl
    if base = "" or id = "" then return ""
    while Right(base, 1) = "/"
        base = Left(base, Len(base) - 1)
    end while
    return base + "/profile-avatars/farm-" + id + ".png"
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
    orig = ""
    t = Type(originalRef)
    if t = "String" or t = "roString" then orig = originalRef
    if selectedRef = orig then return invalid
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
