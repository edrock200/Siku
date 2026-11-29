' SPDX-License-Identifier: AGPL-3.0-or-later
' Where focus lands in a detail page's hero action row (Play, Start Over, Trailer, Edition, Version,
' Audio, Subtitles, Watchlist, Favorite, More): the control the viewer last focused there, else Play,
' as Silo Android TV does since cb588a39f (#1099, TvItemDetailScreen's TvHeroActionFocus, matching
' tvOS). The memory holds a control's identity (its node id), never an index, because the row is
' rebuilt as controls show and hide, and belongs to one title (its content id). It is resolved each
' time it is read and never rewritten by a read: Edition remembered while it is hidden (the next-up
' details reloading on a series page) lands on Version for that read only, and Edition, like Start
' Over, is the target again once it shows. Pure: tests/test_hero_focus.py runs it on the host.

' The memory for a title: { contentId, id }.
function HeroFocus_remember(contentId as dynamic, id as dynamic) as object
    return { contentId: Str_orEmpty(contentId), id: Str_orEmpty(id) }
end function

' The remembered control id for this title, "" when nothing is remembered or it was another title's.
function HeroFocus_for(memory as dynamic, contentId as dynamic) as string
    if memory = invalid or Type(memory) <> "roAssociativeArray" then return ""
    cid = Str_orEmpty(contentId)
    if cid = "" or Str_orEmpty(memory.contentId) <> cid then return ""
    return Str_orEmpty(memory.id)
end function

' The control to focus among the shown ids (in row order): { target, source } with source
' "remembered" (the remembered control), "version" (Edition hidden, Version shown), "play" (nothing
' remembered, or it is gone) or "first" (no Play either). target is "" when no control shows.
function HeroFocus_resolve(remembered as dynamic, shown as dynamic) as object
    ids = {}
    first = ""
    for each s in Arr_or(shown)
        sid = Str_orEmpty(s)
        if sid <> "" then
            ids[sid] = true
            if first = "" then first = sid
        end if
    end for
    r = Str_orEmpty(remembered)
    if r <> "" and ids.DoesExist(r) then return { target: r, source: "remembered" }
    if r = "editionBtn" and ids.DoesExist("versionBtn") then return { target: "versionBtn", source: "version" }
    if ids.DoesExist("playBtn") then return { target: "playBtn", source: "play" }
    return { target: first, source: "first" }
end function

' The console line's tail: "target=versionBtn (remembered=editionBtn)" or "target=playBtn (play)".
function HeroFocus_logText(remembered as dynamic, res as object) as string
    r = Str_orEmpty(remembered)
    tail = "(play)"
    if r <> "" then tail = "(remembered=" + r + ")"
    return "target=" + Str_orEmpty(res.target) + " " + tail
end function
