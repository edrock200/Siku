' Library-scoped title pages (silo-server's catalog.scope_versions_to_library, silo-server #5758;
' adapted from Silo's Roku app silo-roku 1c47941 / bc1f5b9 and Silo Android TV 801955b20). With
' that server setting on, a title read with library_id lists only that library's versions, so a
' title opened inside a library offers only them. Pure: no SceneGraph, no Tx, so the host tests run
' it (tests/test_library_scope.py). Needs Utils.
'
' Where a title opens in a library (DetailScreen params libraryId + scopeFrom):
' - a library page's grid (Browse, A-Z, Genres): that library ("library");
' - a library's Recommended rows: that library, except a collection's row, whose titles may be in
'   other libraries ("library_row");
' - a Home row whose section carries library_id (a row filtered to one library), Continue Watching
'   included ("home_row");
' - a library row's Explore all page: that library, except a collection's row ("row_page").
' Home's Explore all page, collection pages, Favorites / Watchlist / History, Search, a person's
' page, More Like This and the box set paths open titles without one (box set pages pass their
' libraryId for the box set reads only, without scopeFrom). A page opened in a library sends its
' library_id on its item, seasons and episodes reads, and passes it on to the episode, season and
' series pages it opens of the same title. The player's reads, and the next-up episode's own detail
' read on a series page (like Silo's watch state read), are never narrowed: the Version menu offers
' only that episode's files that the library's episode list listed, and every file when none of
' those can start.
' SPDX-License-Identifier: AGPL-3.0-or-later

' A library id as text (a real server may send a number); "" = none.
function LibScope_id(v as dynamic) as string
    return Str_orEmpty(v).Trim()
end function

' The library a Home or library Recommended row's titles open in: on Home (pageLibraryId "") the
' section's own library_id, which the server sets only when the row's filter names one library; on
' a library page that library, except a collection's row. "" = none.
function LibScope_rowLibrary(section as dynamic, pageLibraryId as dynamic) as string
    if Type(section) <> "roAssociativeArray" then return ""
    page = LibScope_id(pageLibraryId)
    if page <> "" then
        if LCase(Str_orEmpty(section.section_type)) = "collection" then return ""
        return page
    end if
    return LibScope_id(section.library_id)
end function

' Where a LibraryPage card opens: { libraryId, origin } ("" / "" = without a library).
' mode: the page's section ("browse", "section", "collection", ...); drillKind: an open drill's kind
' ("collection" inside the Collections grid); scope: an Explore all page's "home" or "library";
' sectionType: that page's section_type.
function LibScope_libraryPage(mode as dynamic, drillKind as dynamic, pageLibraryId as dynamic, scope as dynamic, sectionType as dynamic) as object
    none = { libraryId: "", origin: "" }
    lib = LibScope_id(pageLibraryId)
    if lib = "" then return none
    md = LCase(Str_orEmpty(mode))
    if md = "section" then
        if LCase(Str_orEmpty(scope)) <> "library" then return none
        if LCase(Str_orEmpty(sectionType)) = "collection" then return none
        return { libraryId: lib, origin: "row_page" }
    end if
    if md = "collection" or md = "collections" or md = "favorites" or md = "watchlist" or md = "history" or md = "person" then return none
    if LCase(Str_orEmpty(drillKind)) = "collection" then return none
    return { libraryId: lib, origin: "library" }
end function

' The scope a DetailScreen's reads use, from its params: { libraryId, origin }. Only a page opened by
' one of the paths above (scopeFrom set) is scoped; a box set's libraryId alone scopes nothing.
function LibScope_detail(params as dynamic) as object
    none = { libraryId: "", origin: "" }
    if Type(params) <> "roAssociativeArray" then return none
    origin = Str_orEmpty(params.scopeFrom)
    lib = LibScope_id(params.libraryId)
    if origin = "" or lib = "" then return none
    return { libraryId: lib, origin: origin }
end function

' q with library_id added when the page is scoped (q is changed and returned).
function LibScope_query(q as object, scopeLibraryId as dynamic) as object
    lib = LibScope_id(scopeLibraryId)
    if lib <> "" then q.library_id = lib
    return q
end function

' The console line naming a detail page's scope.
function LibScope_logLine(scope as object, itemType as dynamic) as string
    lib = Str_orEmpty(scope.libraryId)
    if lib = "" then lib = "none"
    origin = Str_orEmpty(scope.origin)
    if origin = "" then origin = "elsewhere"
    return "[siku-detail] detail scope library=" + lib + " from=" + origin + " type=" + LCase(Str_orEmpty(itemType))
end function

' A version Play could start: it has a file id and is not a later part (silo-roku isChoosable).
function LibScope_choosable(v as dynamic) as boolean
    if Type(v) <> "roAssociativeArray" or Str_orEmpty(v.file_id) = "" then return false
    if v.presentation_part_index = invalid then return true
    return Num_or(v.presentation_part_index, 0) <= 1
end function

function LibScope_hasChoosable(detail as dynamic) as boolean
    if Type(detail) <> "roAssociativeArray" then return false
    for each v in Arr_or(detail.versions)
        if LibScope_choosable(v) then return true
    end for
    return false
end function

' The file ids of a read's files or versions (an episode list entry's `files`, else its `versions`).
function LibScope_fileIds(entry as dynamic) as object
    out = []
    if Type(entry) <> "roAssociativeArray" then return out
    list = Arr_or(entry.files)
    if list.Count() = 0 then list = Arr_or(entry.versions)
    for each f in list
        if Type(f) = "roAssociativeArray" then
            fid = Str_orEmpty(f.file_id)
            if fid <> "" then out.Push(fid)
        end if
    end for
    return out
end function

' detail with only the versions whose file is in fileIds (silo-roku catalog.selection.scoped). detail
' is returned as it is without fileIds, or when none of its versions in them can start: an episode
' with no file in the library, or a list read before a file changed.
function LibScope_filterVersions(detail as dynamic, fileIds as dynamic) as dynamic
    if Type(detail) <> "roAssociativeArray" then return detail
    ids = Arr_or(fileIds)
    if ids.Count() = 0 then return detail
    wanted = {}
    for each id in ids
        wanted[Str_orEmpty(id)] = true
    end for
    kept = []
    choosable = false
    for each v in Arr_or(detail.versions)
        if Type(v) = "roAssociativeArray" and wanted.DoesExist(Str_orEmpty(v.file_id)) then
            kept.Push(v)
            if LibScope_choosable(v) then choosable = true
        end if
    end for
    if not choosable then return detail
    out = {}
    out.Append(detail)
    out.versions = kept
    return out
end function

' A scoped detail that lists no version Play could start, with every file instead: the versions and
' playback variants of the same title read without library_id (wide). detail otherwise.
function LibScope_withWideVersions(detail as dynamic, wide as dynamic) as dynamic
    if Type(detail) <> "roAssociativeArray" or Type(wide) <> "roAssociativeArray" then return detail
    if LibScope_hasChoosable(detail) then return detail
    if Str_orEmpty(wide.content_id) <> Str_orEmpty(detail.content_id) then return detail
    if not LibScope_hasChoosable(wide) then return detail
    out = {}
    out.Append(detail)
    out.versions = wide.versions
    out.playback_variants = wide.playback_variants
    return out
end function
