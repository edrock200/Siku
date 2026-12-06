' SPDX-License-Identifier: AGPL-3.0-or-later
' A season list row whose one video plays several consecutive episodes (a file named S12E15-E16;
' Silo Android #1098, adapted from silo-roku 4a3b767 / #114). The server lists it once, as its first
' episode, with `episode_number_end` and the later episodes in `spanned_episodes` ({content_id,
' episode_number, title, overview, machine_translated_fields}), which are not rows of their own.
' A row with a range but no spanned episodes, or the reverse, is a single episode.
' Pure: no node access, so tests/test_episode_range.py runs it on the host.

' The row's spanned episodes that carry an id, in order.
function EpRange_spanned(row as dynamic) as object
    out = []
    if row = invalid or Type(row) <> "roAssociativeArray" then return out
    for each e in Arr_or(row.spanned_episodes)
        if e <> invalid and Type(e) = "roAssociativeArray" and not Str_isEmpty(e.content_id) then out.Push(e)
    end for
    return out
end function

' The last episode number the row plays (S01E02-E03 gives 3), or -1 for a single episode.
function EpRange_end(row as dynamic) as integer
    if row = invalid or Type(row) <> "roAssociativeArray" then return -1
    first = Num_or(row.episode_number, -1)
    last = Num_or(row.episode_number_end, -1)
    if first < 0 or last <= first then return -1
    if EpRange_spanned(row).Count() = 0 then return -1
    return Int(last)
end function

' How many episodes the row's video plays (2 for E15-E16); 1 for a single episode.
function EpRange_count(row as dynamic) as integer
    if EpRange_end(row) < 0 then return 1
    return EpRange_spanned(row).Count() + 1
end function

' Every episode the row's video plays, the row's own first, as {id, number, title, overview,
' machineTranslated}; none for a single episode.
function EpRange_parts(row as dynamic) as object
    if EpRange_end(row) < 0 then return []
    out = [EpRange_partOf(row)]
    for each e in EpRange_spanned(row)
        out.Push(EpRange_partOf(e))
    end for
    return out
end function

function EpRange_partOf(e as object) as object
    mt = false
    for each f in Arr_or(e.machine_translated_fields)
        if LCase(Str_orEmpty(f)) = "overview" then mt = true
    end for
    return { id: Str_orEmpty(e.content_id), number: Int(Num_or(e.episode_number, -1)), title: Str_orEmpty(e.title), overview: Str_orEmpty(e.overview), machineTranslated: mt }
end function

' Whether the parts' descriptions differ (trimmed), so the page offers a tab per episode; when they
' share one, or none has one, the page shows the first's alone.
function EpRange_partsDiffer(parts as object) as boolean
    if parts.Count() < 2 then return false
    first = Str_orEmpty(parts[0].overview).Trim()
    for i = 1 to parts.Count() - 1
        if Str_orEmpty(parts[i].overview).Trim() <> first then return true
    end for
    return false
end function

' The index in rows of the row whose video also plays the folded episode id (one of its later
' episodes), or -1 when no row folds it.
function EpRange_anchorIndex(rows as object, id as string) as integer
    if id = "" then return -1
    for i = 0 to rows.Count() - 1
        for each e in EpRange_spanned(rows[i])
            if Str_orEmpty(e.content_id) = id then return i
        end for
    end for
    return -1
end function

' The index in rows of the row for id: its own, else the row whose video folds it; -1 for neither.
function EpRange_rowIndex(rows as object, id as string) as integer
    if id = "" then return -1
    for i = 0 to rows.Count() - 1
        if rows[i] <> invalid and Str_orEmpty(rows[i].content_id) = id then return i
    end for
    return EpRange_anchorIndex(rows, id)
end function
