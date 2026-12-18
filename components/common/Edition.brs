' Editions (cuts) of a title and the file Version Auto picks within one (Silo Android #899,
' shared/.../playback/DetailVersionSelector.kt and model/catalog/PlaybackEditions.kt). Since Silo
' Android ecd342310 / #1133 and silo-roku cbdaf13 / #128 every Silo client trusts the server's order
' for both: the server lists editions and versions in the order it recommends. Pure: no SceneGraph,
' no Tx, so the host tests run it (tests/test_edition.py). Include with
' <script uri="pkg:/components/common/Edition.brs" />; needs Utils.
'
' Edition picks the cut; Version picks the file. Version Auto is a first-part file of the edition
' for the quality preference and never changes the edition:
' - an explicit Version pick (pinned file id) wins;
' - the edition is the viewer's pick, else the one last played (user_data.last_edition_key, where
'   a present "" names the unnamed edition, then the edition of last_file_id), else the first
'   edition in server order (playback_variants' order, else first appearance in versions);
' - Auto keeps the server's list order: the first file at or below the preference, else the first
'   file of the lowest resolution above it, else (no resolution known) the first file;
' - while the title has a resume point, a later part of a multi-part copy the viewer stopped in is
'   kept, so Resume continues that part; otherwise Auto starts at part 1.
' SPDX-License-Identifier: AGPL-3.0-or-later

' The server's resolution rank (its `access` quality order, with the 4K and 8K aliases); 0 = unknown.
function Edition_rank(value as dynamic) as integer
    r = LCase(Str_orEmpty(value)).Trim()
    if r = "480p" then return 1
    if r = "720p" then return 2
    if r = "1080p" then return 3
    if r = "2160p" or r = "4k" then return 4
    if r = "4320p" or r = "8k" then return 5
    return 0
end function

' The rank a quality preference caps Auto at; 0 = no cap (Auto, Original, or no resolution).
function Edition_cap(quality as dynamic) as integer
    q = LCase(Str_orEmpty(quality)).Trim()
    dash = Instr(1, q, "-")
    if dash > 0 then q = Left(q, dash - 1)
    return Edition_rank(q)
end function

' An edition key as it names an edition: trimmed, with a missing key the unnamed edition "".
function Edition_key(key as dynamic) as string
    return Str_orEmpty(key).Trim()
end function

' An edition's display name: its raw name, else its key in words ("directors_cut" → "Directors Cut",
' "imax" → "IMAX"), else "" (the caller says "Standard").
function Edition_label(raw as dynamic, key as dynamic) as string
    r = Str_orEmpty(raw).Trim()
    if r <> "" then return r
    k = Str_orEmpty(key).Trim()
    if k = "" then return ""
    words = []
    for each part in CreateObject("roRegex", "[_\-]+", "").Split(k)
        if part <> "" then
            if LCase(part) = "imax" then
                words.Push("IMAX")
            else
                words.Push(UCase(Left(part, 1)) + Mid(part, 2))
            end if
        end if
    end for
    return words.Join(" ")
end function

' ---------- Parts (PlaybackParts.kt) ----------

function Edition_isPart(v as object) as boolean
    k = Str_orEmpty(v.presentation_kind)
    return (k = "multipart_movie" or k = "split_episode") and v.presentation_part_index <> invalid
end function

function Edition_partIndex(v as object) as integer
    return Int(Num_or(v.presentation_part_index, 0))
end function

function Edition_samePresentation(a as object, b as object) as boolean
    return Str_orEmpty(a.presentation_kind) = Str_orEmpty(b.presentation_kind) and Str_orEmpty(a.presentation_group_key) = Str_orEmpty(b.presentation_group_key) and Str_orEmpty(a.edition_key) = Str_orEmpty(b.edition_key)
end function

' The first part of sel's presentation (preferring sel's resolution); anything that is not a later
' part is returned as it is.
function Edition_firstPart(all as object, sel as object) as object
    ' Index loops throughout: callers walk the same array (brs-engine shares one for-each position).
    if not Edition_isPart(sel) then return sel
    first = invalid
    for i = 0 to all.Count() - 1
        v = all[i]
        if Edition_isPart(v) and Edition_samePresentation(v, sel) then
            n = Edition_partIndex(v)
            if first = invalid then
                first = n
            else if n < first then
                first = n
            end if
        end if
    end for
    if first = invalid then return sel
    if Edition_partIndex(sel) = first then return sel
    pick = invalid
    for i = 0 to all.Count() - 1
        v = all[i]
        if Edition_isPart(v) and Edition_samePresentation(v, sel) and Edition_partIndex(v) = first then
            if Str_orEmpty(v.resolution) = Str_orEmpty(sel.resolution) then return v
            if pick = invalid then pick = v
        end if
    end for
    if pick = invalid then return sel
    return pick
end function

' The files of list that start their presentation (Auto never starts on a later part); all of
' them when none does.
function Edition_firstParts(list as object) as object
    out = []
    for i = 0 to list.Count() - 1
        v = list[i]
        if Str_orEmpty(Edition_firstPart(list, v).file_id) = Str_orEmpty(v.file_id) then out.Push(v)
    end for
    if out.Count() = 0 then return list
    return out
end function

' ---------- Editions (PlaybackEditions.kt) ----------

' The editions of a title, one per edition key in server order (playback_variants' order, else
' first appearance in versions), every presentation of a cut merged:
'   { id: trimmed key ("" = unnamed), label: Edition_label ("" = Standard), raw,
'     files: the files the Version menu offers, in server order (each presentation's first part
'            with variants, else every file of the edition),
'     fileIds: { "<file_id>": true } for every file of the edition, all parts }
function Edition_list(versions as dynamic, variants as dynamic) as object
    versions = Arr_or(versions)
    variants = Arr_or(variants)
    byId = {}
    for i = 0 to versions.Count() - 1
        v = versions[i]
        if Type(v) = "roAssociativeArray" then
            fid = Str_orEmpty(v.file_id)
            if fid <> "" and not byId.DoesExist(fid) then byId[fid] = v
        end if
    end for
    keys = []
    groups = {}
    out = []
    if variants.Count() > 0 then
        for each pv in variants
            if Type(pv) = "roAssociativeArray" then
                k = Edition_key(pv.edition_key)
                gk = "k" + k ' "k" keeps the unnamed edition's empty key a usable AA key
                if not groups.DoesExist(gk) then
                    groups[gk] = { raws: [], choiceIds: {}, fileIds: {} }
                    keys.Push(k)
                end if
                g = groups[gk]
                g.raws.Push(pv.edition_raw)
                firstPart = invalid
                for each part in Arr_or(pv.parts)
                    if Type(part) = "roAssociativeArray" then
                        for each pf in Arr_or(part.versions)
                            if Type(pf) = "roAssociativeArray" and not Str_isEmpty(pf.file_id) then g.fileIds[Str_orEmpty(pf.file_id)] = true
                        end for
                        if firstPart = invalid or Num_or(part.part_index, 0) < Num_or(firstPart.part_index, 0) then firstPart = part
                    end if
                end for
                if firstPart <> invalid then
                    for each pf in Arr_or(firstPart.versions)
                        if Type(pf) = "roAssociativeArray" then
                            fid = Str_orEmpty(pf.file_id)
                            if byId.DoesExist(fid) then g.choiceIds[fid] = true
                        end if
                    end for
                end if
            end if
        end for
        for each k in keys
            g = groups["k" + k]
            files = []
            for each v in versions
                if Type(v) = "roAssociativeArray" and g.choiceIds.DoesExist(Str_orEmpty(v.file_id)) and Edition_indexOf(files, v) < 0 then files.Push(v)
            end for
            if files.Count() > 0 then out.Push(Edition_make(k, g.raws, files, g.fileIds))
        end for
        return out
    end if
    for each v in versions
        if Type(v) = "roAssociativeArray" then
            k = Edition_key(v.edition_key)
            gk = "k" + k
            if not groups.DoesExist(gk) then
                groups[gk] = { raws: [], files: [], fileIds: {} }
                keys.Push(k)
            end if
            g = groups[gk]
            g.raws.Push(v.edition_raw)
            g.files.Push(v)
            g.fileIds[Str_orEmpty(v.file_id)] = true
        end if
    end for
    for each k in keys
        g = groups["k" + k]
        out.Push(Edition_make(k, g.raws, g.files, g.fileIds))
    end for
    return out
end function

function Edition_make(key as string, raws as object, files as object, fileIds as object) as object
    raw = ""
    for each r in raws
        if raw = "" then raw = Str_orEmpty(r).Trim()
    end for
    return { id: key, label: Edition_label(raw, key), raw: raw, files: files, fileIds: fileIds }
end function

function Edition_indexOf(list as object, v as object) as integer
    fid = Str_orEmpty(v.file_id)
    for i = 0 to list.Count() - 1
        if Str_orEmpty(list[i].file_id) = fid then return i
    end for
    return -1
end function

' The place of the edition holding fileId, else -1.
function Edition_holding(editions as object, fileId as string) as integer
    if fileId = "" then return -1
    for i = 0 to editions.Count() - 1
        if editions[i].fileIds.DoesExist(fileId) then return i
    end for
    return -1
end function

function Edition_find(editions as object, id as dynamic) as integer
    if id = invalid then return -1
    k = Edition_key(id)
    for i = 0 to editions.Count() - 1
        if editions[i].id = k then return i
    end for
    return -1
end function

' ---------- Version Auto ----------

' Version Auto among candidates (in server order) for cap (0 = none), keeping the server's order:
' the first file at or below it, else the first file of the lowest resolution above it; a file of
' unknown resolution only when no file's resolution is known (then the first file).
function Edition_autoAmong(candidates as object, cap as integer) as dynamic
    if candidates.Count() = 0 then return invalid
    closest = invalid
    for i = 0 to candidates.Count() - 1
        v = candidates[i]
        r = Edition_rank(v.resolution)
        if r > 0 then
            if cap <= 0 or r <= cap then return v
            if closest = invalid then
                closest = v
            else if r < Edition_rank(closest.resolution) then
                closest = v
            end if
        end if
    end for
    if closest <> invalid then return closest
    return candidates[0]
end function

' The file Version Auto picks in an edition (picking the edition keeps it).
function Edition_autoFile(edition as object, quality as dynamic) as dynamic
    return Edition_autoAmong(Edition_firstParts(edition.files), Edition_cap(quality))
end function

' Whether the title has a resume point: a saved position above 0 (the played flag is ignored; the
' server resets the position when a title finishes and keeps played set during a rewatch).
function Edition_inProgress(userData as dynamic) as boolean
    if Type(userData) <> "roAssociativeArray" then return false
    return Num_or(userData.position_seconds, 0) > 0
end function

' What the page shows for an item detail (versions, playback_variants, user_data):
'   { version: the file shown and played (invalid without versions), editions: Edition_list,
'     edition: the place of the current edition (-1 with no editions),
'     source: "pinned" | "picked" | "last_edition" | "last_file" | "server_first" | "none" (how
'             the edition was chosen; "none" without editions),
'     laterPart: true when Auto kept the later part being resumed }
' pinnedFileId: the Version pick ("" = Auto). editionId: the Edition pick (invalid = none).
function Edition_resolve(detail as dynamic, pinnedFileId as string, editionId as dynamic, quality as dynamic) as object
    out = { version: invalid, editions: [], edition: -1, source: "none", laterPart: false }
    if Type(detail) <> "roAssociativeArray" then return out
    versions = []
    for each v in Arr_or(detail.versions)
        if Type(v) = "roAssociativeArray" then versions.Push(v)
    end for
    if versions.Count() = 0 then return out
    editions = Edition_list(versions, detail.playback_variants)
    out.editions = editions
    if pinnedFileId <> "" then
        for each v in versions
            if Str_orEmpty(v.file_id) = pinnedFileId then
                out.version = v
                out.edition = Edition_holding(editions, pinnedFileId)
                out.source = "pinned"
                return out
            end if
        end for
    end if
    if editions.Count() = 0 then
        out.version = Edition_autoAmong(Edition_firstParts(versions), Edition_cap(quality))
        return out
    end if
    ud = detail.user_data
    if Type(ud) <> "roAssociativeArray" then ud = {}
    lastFileId = Str_orEmpty(ud.last_file_id)
    at = Edition_find(editions, editionId)
    out.source = "picked"
    ' A present last_edition_key, "" included (the unnamed edition), names the last-played edition.
    lastKey = ud.last_edition_key
    hasLastKey = Type(lastKey) = "roString" or Type(lastKey) = "String"
    if at < 0 and hasLastKey then
        at = Edition_find(editions, lastKey)
        out.source = "last_edition"
    end if
    if at < 0 then
        at = Edition_holding(editions, lastFileId)
        out.source = "last_file"
    end if
    if at < 0 then
        at = 0
        out.source = "server_first"
    end if
    out.edition = at
    edition = editions[at]
    if Edition_inProgress(ud) and edition.fileIds.DoesExist(lastFileId) then
        for i = 0 to versions.Count() - 1
            v = versions[i]
            if Str_orEmpty(v.file_id) = lastFileId then
                if Str_orEmpty(Edition_firstPart(versions, v).file_id) <> lastFileId then
                    out.version = v
                    out.laterPart = true
                    return out
                end if
            end if
        end for
    end if
    out.version = Edition_autoFile(edition, quality)
    return out
end function

' The file id Play sends for the shown file, so Play starts the file the page shows: always for
' a Version pick or a file whose tracks were picked; for an Auto file unless it is the last-played
' file (the player picks that one itself and keeps a multi-part start on part 1). "" = send none.
function Edition_playFileId(shown as dynamic, pinned as boolean, tracksPicked as boolean, lastFileId as dynamic) as string
    if Type(shown) <> "roAssociativeArray" then return ""
    fid = Str_orEmpty(shown.file_id)
    if fid = "" then return ""
    if pinned or tracksPicked or fid <> Str_orEmpty(lastFileId) then return fid
    return ""
end function

' ---------- Resume per edition (Silo Android #1263, DetailResume.kt) ----------

' A saved position the Play button resumes from: more than 30 s in and not within 5 s of a known end
' (a rewatch keeps one even while the played flag is set); 0 for none.
function Edition_resumeSeconds(userData as dynamic) as float
    if userData = invalid or Type(userData) <> "roAssociativeArray" then return 0
    p = Num_or(userData.position_seconds, 0)
    if p <= 30 then return 0
    d = Num_or(userData.duration_seconds, 0)
    if d > 0 and p >= d - 5 then return 0
    return p
end function

' Whether the saved position belongs to the shown file: encodes of one cut share progress, another cut
' does not, and each part of a multi-part video keeps its own clock. The last-played file decides,
' else the saved edition key; with neither the position is kept.
function Edition_savedPositionMatches(userData as dynamic, shown as dynamic, versions as dynamic) as boolean
    if shown = invalid or Type(shown) <> "roAssociativeArray" then return true
    if userData = invalid or Type(userData) <> "roAssociativeArray" then return true
    lastId = Str_orEmpty(userData.last_file_id)
    last = invalid
    if lastId <> "" then
        for each v in Arr_or(versions)
            if Type(v) = "roAssociativeArray" and Str_orEmpty(v.file_id) = lastId then last = v
        end for
    end if
    if last <> invalid and Str_orEmpty(last.file_id) <> Str_orEmpty(shown.file_id) then
        if Edition_partOr1(last.presentation_part_index) <> Edition_partOr1(shown.presentation_part_index) then return false
        multi = false
        for each v in [last, shown]
            if Edition_partOr1(v.presentation_part_total) > 1 or Edition_partOr1(v.presentation_part_index) > 1 then multi = true
        end for
        if multi and Str_orEmpty(last.presentation_group_key) <> Str_orEmpty(shown.presentation_group_key) then return false
    end if
    if last <> invalid then
        saved = last.edition_key
    else
        saved = userData.last_edition_key
        if not (Type(saved) = "roString" or Type(saved) = "String") then return true
    end if
    return Edition_key(saved) = Edition_key(shown.edition_key)
end function

function Edition_partOr1(v as dynamic) as integer
    n = Int(Num_or(v, 1))
    if v = invalid then n = 1
    return n
end function

' The Play button's shading: the share of the title already watched, or -1 with no known duration.
function Edition_resumeFraction(position as float, duration as dynamic) as float
    d = Num_or(duration, 0)
    if position <= 0 or d <= 0 then return -1
    f = position / d
    if f > 1 then f = 1
    return f
end function
