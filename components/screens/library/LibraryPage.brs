' SPDX-License-Identifier: AGPL-3.0-or-later

sub init()
    m.titleLabel = m.top.findNode("titleLabel")
    m.countLabel = m.top.findNode("countLabel")
    m.controls = m.top.findNode("controls")
    m.backPill = m.top.findNode("backPill")
    m.sortPill = m.top.findNode("sortPill")
    m.filterPill = m.top.findNode("filterPill")
    m.clearPill = m.top.findNode("clearPill")
    m.shufflePill = m.top.findNode("shufflePill")
    m.chips = m.top.findNode("chips")
    m.grid = m.top.findNode("grid")
    m.rail = m.top.findNode("rail")
    m.spinner = m.top.findNode("spinner")
    m.status = m.top.findNode("status")
    m.statusTitle = m.top.findNode("statusTitle")
    m.statusBody = m.top.findNode("statusBody")
    m.retryBtn = m.top.findNode("retryBtn")
    m.sortPanel = m.top.findNode("sortPanel")
    m.filterPanel = m.top.findNode("filterPanel")
    m.filterFly = m.top.findNode("filterFly")
    m.menu = m.top.findNode("menu")
    m.pressTimer = m.top.findNode("pressTimer")
    m.pendingSelect = invalid
    m.retryAction = "retry"  ' the status button: "retry" (Retry) or "back" (an empty collection)
    LongPress_init()

    m.grid.observeField("itemFocused", "onGridFocused")
    m.grid.observeField("itemSelected", "onGridSelected")
    ' Card overlays (CardOverlayKeys.brs): draw the grid's cards again with a new document, watched
    ' only while the page shows (onPageShown / onPageHidden), so nothing on m.global holds a page
    ' the shell or an "Explore all" screen has let go.
    m.overlayRev = CardOverlay_revision()
    m.backPill.observeField("buttonSelected", "onBackPill")
    m.sortPill.observeField("buttonSelected", "openSortPanel")
    m.filterPill.observeField("buttonSelected", "openFilterPanel")
    m.clearPill.observeField("buttonSelected", "clearFilters")
    m.shufflePill.observeField("buttonSelected", "shuffle")
    m.retryBtn.observeField("buttonSelected", "onStatusButton")
    m.errClearBtn = m.top.findNode("errClearBtn")
    m.errClearBtn.observeField("buttonSelected", "clearFilters")
    m.sortPanel.observeField("rowSelected", "onSortChosen")
    m.filterPanel.observeField("rowSelected", "onFilterMainChosen")
    m.filterPanel.observeField("rowFocused", "onFilterMainFocused")
    m.filterPanel.observeField("exitRight", "enterFilterFly")
    m.filterFly.observeField("rowSelected", "onFilterValueChosen")
    m.filterFly.observeField("exitLeft", "leaveFilterFly")
    m.rail.observeField("prefixSelected", "onPrefixSelected")
    m.rail.observeField("exitLeft", "onRailExit")
    m.menu.observeField("chosen", "onMenuChosen")
    m.menu.observeField("dismissed", "onMenuDismissed")
    m.pressTimer.observeField("fire", "onPressHeld")
    m.top.observeField("params", "onParams")

    ' The sort list follows the page and the library (CatalogSort.brs, Silo Android #843); the
    ' server's shown rating sources decide the Rotten Tomatoes rows.
    m.ratingSources = CatalogSort_cachedSources()
    m.sortField = "title"
    m.sortDesc = false
    m.genre = ""            ' the Genres view's chip (one genre; not the filter panel)
    m.facetSel = {}         ' the filter panel's applied facets (LibraryFilters.brs)
    m.matchAll = true
    m.draftSel = {}         ' the panel's selection while it is open; applied when it closes
    m.draftMatch = true
    m.namePrefix = ""
    m.facets = invalid
    m.filterFacet = ""
    m.cards = []
    m.loadedAt = 0
    m.artReloadAt = 0
    m.refresh = invalid
    m.loadedRev = -1        ' DataRev_current() when page 1 was last read (DataRevision.brs)
    m.listEditTimer = invalid
    m.win = invalid         ' GridWindow.brs: the pages held in the grid (Browse-style grids only)
    m.nextCursor = ""
    m.hasMore = false
    m.loading = false
    m.loadingMore = false
    m.moreFailures = 0      ' consecutive failed "load more" pages (Library_moreRetryDelay)
    m.moreRetryAt = 0
    m.loaded = false
    m.requestSeq = 0
    ' Drill-in from a list grid: {kind: "collection", collectionId, title} from the Collections list, or
    ' {kind: "group", field: "author"|"series", name, title, subtitle} from the Authors / Series groups.
    m.drill = invalid
    m.optionsTarget = invalid
    m.chipNodes = []
    m.chipValues = []
    m.chipFocus = 0
    ' Room inside each grid cell: MarkupGrid clips to its bounds, so the scaled first column / row
    ' needs 20 px (1.10 × half the card) + glow on the left and 30 px on top; the same 30 px below
    ' keeps the focused card's caption (pushed down by the scale) inside the cell.
    m.insetX = 20
    m.insetY = 30
    m.cardStyle = "poster"
    m.gridY = 284
    m.top.focusable = true
    m.mode = "browse"
end sub

' ---------- Params / variants ----------

function prm(key as string, default = "" as dynamic) as dynamic
    p = m.top.params
    if p = invalid then return default
    v = p[key]
    if v = invalid then return default
    return v
end function

sub onParams()
    m.mode = LCase(Str_orEmpty(prm("section", "browse")))
    if m.mode = "" then m.mode = "browse"
    if m.mode = "favorites" or m.mode = "watchlist" then m.sortField = ""
    if m.mode = "collection" then m.sortField = ""
    if m.mode = "alphabet" then
        m.sortField = "title"
        m.sortDesc = false
    end if
    ' Browse brings back this library's saved sort and filters (the A–Z jump is per visit).
    if m.mode = "browse" then restoreBrowseState()
    layoutPage()
    m.loaded = false
end sub

' ---------- Saved Browse sort and filters (BrowsePrefsStore, #468 / #532) ----------
' Kept on this Roku per server, profile and library, and per media type in a mixed library's
' Movies / Series view, as Android TV does. "Preserve sort & filters" (default on) gates it;
' turning it off forgets the saved state.

' The registry key for this Browse view, or "" when nothing may be saved (no profile, not Browse).
function browsePrefsKey() as string
    if m.mode <> "browse" then return ""
    s = m.global.session
    profile = Str_orEmpty(s.profileId)
    lib = Str_orEmpty(prm("libraryId"))
    if profile = "" or lib = "" then return ""
    server = Str_orEmpty(s.serverId)
    if server = "" then server = Str_orEmpty(s.serverUrl)
    key = "browsePrefs." + server + "." + profile + "." + lib
    mt = Str_orEmpty(prm("mediaType"))
    if mt <> "" then key = key + ".type-" + mt
    return key
end function

function browsePrefs() as object
    key = browsePrefsKey()
    if key = "" then return { preserve: true }
    v = Registry_read(key, invalid)
    if v = invalid or Type(v) <> "roAssociativeArray" then return { preserve: true }
    if v.preserve <> false then v.preserve = true
    return v
end function

function preserveFilters() as boolean
    return browsePrefs().preserve
end function

sub restoreBrowseState()
    p = browsePrefs()
    if p.preserve <> true or p.state = invalid or Type(p.state) <> "roAssociativeArray" then return
    st = p.state
    ' A known sort comes back even where this library's list would not offer it (it stays listed);
    ' only a sort this client does not know is dropped (Silo Android #843).
    field = Str_orEmpty(st.sort)
    if field <> "" then field = CatalogSort_canonical(field)
    if Str_orEmpty(st.sort) = "" or field <> "" then
        m.sortField = field
        m.sortDesc = st.desc = true
    end if
    ' Facets with several values and Match all / any; a save from before v0.1.31 ({genre,
    ' watchStatus}) reads as the same filters. Only values the fixed facets offer come back.
    r = LibF_restore(st)
    m.facetSel = r.sel
    m.matchAll = r.matchAll
end sub

' Saves the Browse grid's own sort and filters (not the A–Z jump) while preserve is on.
sub saveBrowseState()
    key = browsePrefsKey()
    if key = "" then return
    p = browsePrefs()
    if p.preserve <> true then return
    matchMode = "all"
    if not m.matchAll then matchMode = "any"
    Registry_write(key, { preserve: true, state: { sort: m.sortField, desc: m.sortDesc, facets: LibF_copy(m.facetSel), match: matchMode } })
end sub

' The toggle takes effect at once: off forgets the saved state, on saves the current one.
sub setPreserveFilters(enabled as boolean)
    key = browsePrefsKey()
    if key = "" then return
    Registry_write(key, { preserve: enabled })
    if enabled then saveBrowseState()
end sub

' Authors / Series: a grid of audiobook groups (GET /api/v2/catalog/audiobook-groups).
function isGroupsMode() as boolean
    return m.mode = "authors" or m.mode = "series"
end function

function groupBy() as string
    if m.mode = "authors" then return "author"
    if m.mode = "series" then return "series"
    return ""
end function

function groupsLabel() as string
    if m.mode = "authors" then return Tx("Authors")
    return Tx("Series")
end function

function inGroupDrill() as boolean
    return m.drill <> invalid and m.drill.kind = "group"
end function

' Audiobook and album covers are square; everything else is a 2:3 poster.
function gridStyle() as string
    if isGroupsMode() and m.drill = invalid then return "square"
    libMode = LCase(Str_orEmpty(prm("mode")))
    if libMode = "audiobooks" or libMode = "music" then return "square"
    return "poster"
end function

function currentTitle() as string
    t = Str_orEmpty(prm("title"))
    if t <> "" then return t
    if m.drill <> invalid then return Str_orEmpty(m.drill.title)
    if m.mode = "favorites" then return Tx("Favorites")
    if m.mode = "watchlist" then return Tx("Watchlist")
    if m.mode = "history" then return Tx("Watch History")
    if m.mode = "collection" then return Str_orEmpty(prm("collectionTitle"))
    if m.mode = "person" then return Str_orEmpty(prm("personName"))
    name = Str_orEmpty(prm("libraryName"))
    suffix = ""
    if m.mode = "collections" then suffix = Tx("Collections")
    if m.mode = "alphabet" then suffix = "A-Z"
    if m.mode = "genres" then suffix = Tx("Genres")
    if isGroupsMode() then suffix = groupsLabel()
    if suffix <> "" then
        if name <> "" then return name + " · " + suffix
        return suffix
    end if
    return name
end function

function showsControls() as boolean
    if m.drill <> invalid then return m.drill.kind = "group"
    return m.mode = "browse" or m.mode = "favorites" or m.mode = "watchlist" or m.mode = "collection" or m.mode = "person"
end function

' The A–Z rail: Browse (while sorted by title, like TvLibraryDetailScreen) and the A-Z section.
function railAvailable() as boolean
    if m.drill <> invalid then return false
    if m.mode <> "browse" and m.mode <> "alphabet" then return false
    return m.sortField = "title"
end function

' Columns follow the poster-size preference; cells fill the 1780 px content width and carry the inset.
sub applyGridMetrics()
    m.cardStyle = gridStyle()
    cols = Theme_gridColumns()
    cellW = Int((1780 - (cols - 1) * 40) / cols)
    if m.cardStyle = "square" then
        imgH = cellW
    else
        imgH = Int(cellW * 3 / 2)
    end if
    m.grid.numColumns = cols
    m.grid.itemSize = [cellW + 2 * m.insetX, imgH + 90 + 2 * m.insetY]
    m.grid.itemSpacing = [40 - 2 * m.insetX, 60 - 2 * m.insetY]
end sub

sub layoutPage()
    m.titleLabel.text = currentTitle()
    hosted = prm("hostedInShell", true) <> false
    if hosted then
        titleY = 128
    else
        titleY = 80
    end if
    m.titleLabel.translation = [80, titleY]
    m.titleLabel.width = 0
    tw = Int(Label_width(m.titleLabel))
    m.titleLabel.width = 1400
    m.countLabel.translation = [80 + tw + 20, titleY + 14]
    hasControls = showsControls()
    hasChips = m.mode = "genres" and m.drill = invalid
    m.controls.visible = hasControls
    m.chips.visible = hasChips
    if hasControls or hasChips then
        rowY = titleY + 68
        m.controls.translation = [80, rowY]
        m.chips.translation = [80, rowY]
        gridY = titleY + 68 + 56 + 32
        if hasControls then
            m.backPill.visible = inGroupDrill()
            m.sortPill.visible = not inGroupDrill()
            m.filterPill.visible = m.mode = "browse"
            m.shufflePill.visible = shuffleOffered()
            layoutPills()
        end if
    else
        gridY = titleY + 88
    end if
    m.gridY = gridY
    applyGridMetrics()
    m.grid.translation = [80 - m.insetX, gridY - m.insetY]
    m.rail.railTop = gridY
    m.rail.railBottom = 1040
    updateRail()
    updateSortPill()
end sub

function allPills() as object
    return [m.backPill, m.sortPill, m.filterPill, m.clearPill, m.shufflePill]
end function

sub layoutPills()
    x = 0
    for each pill in allPills()
        if pill.visible then
            pill.translation = [x, 0]
            x = x + pill.width + 16
        end if
    end for
end sub

function visiblePills() as object
    out = []
    if not m.controls.visible then return out
    for each pill in allPills()
        if pill.visible then out.Push(pill)
    end for
    return out
end function

sub updateRail()
    show = railAvailable()
    if not show and m.rail.hasFocus() then onRailExit()
    m.rail.visible = show
    m.rail.selected = m.namePrefix
end sub

' ---------- Lifecycle ----------

sub onPageShown()
    if not m.loaded and not m.loading then
        reload()
    else if m.loaded and not m.loading and isPersonalList() and DataRev_current() <> m.loadedRev then
        ' Favorites / Watchlist / History changed elsewhere (a detail page, playback, a card menu):
        ' read the list again, back to the card that had focus.
        refreshInPlace("changed")
    else if m.loaded and not m.loading and Fresh_isStale(m.loadedAt, Time_nowSeconds()) then
        ' Signed artwork in an old answer may have expired (Freshness.brs): read again, back to the
        ' card that had focus.
        refreshInPlace("stale")
    end if
    ' The Shuffle pill follows the server's capability (hidden until it says available).
    Shuffle_refreshCaps("onShuffleCaps")
    updateShufflePill()
    if CardOverlay_watch("onCardOverlays", m.overlayRev) then onCardOverlays()
end sub

sub onPageHidden()
    CardOverlay_unwatch()
end sub

sub onShuffleCaps(event as object)
    Shuffle_storeCaps(event)
    updateShufflePill()
end sub

sub updateShufflePill()
    if not m.controls.visible then return
    show = shuffleOffered()
    if show <> m.shufflePill.visible then
        if m.shufflePill.hasFocus() and not show then m.sortPill.setFocus(true)
        m.shufflePill.visible = show
        layoutPills()
    end if
end sub

sub focusContent()
    if m.menu.visible then
        m.menu.setFocus(true)
    else if m.sortPanel.visible then
        m.sortPanel.setFocus(true)
    else if m.filterFly.hasFocus() or (m.filterPanel.visible and not m.filterPanel.hasFocus() and m.filterFly.visible and m.flyActive = true) then
        m.filterFly.setFocus(true)
    else if m.filterPanel.visible then
        m.filterPanel.setFocus(true)
    else if m.grid.visible and m.cards.Count() > 0 then
        m.grid.setFocus(true)
    else if m.retryBtn.visible then
        m.retryBtn.setFocus(true)
    else if m.chips.visible and m.chipNodes.Count() > 0 then
        focusChip(m.chipFocus)
    else if visiblePills().Count() > 0 then
        pills = visiblePills()
        pills[0].setFocus(true)
    else
        m.top.setFocus(true)
    end if
end sub

' ---------- Loading ----------

sub reload()
    ' Retry (or Clear filters) and the grid hide below: park focus on the page so the answer can
    ' move it (setCards / showEmpty / showError act only while the page itself holds focus).
    if m.retryBtn.hasFocus() or m.errClearBtn.hasFocus() or m.grid.hasFocus() then m.top.setFocus(true)
    if showsControls() then requestRatingSources()
    m.loadedAt = 0
    m.refresh = invalid
    m.cards = []
    m.win = invalid
    m.nextCursor = ""
    m.hasMore = false
    m.moreFailures = 0
    m.moreRetryAt = 0
    m.grid.content = invalid
    m.grid.visible = false
    m.status.visible = false
    if not inGroupDrill() then m.countLabel.visible = false
    m.loaded = false
    m.loading = true
    m.spinner.visible = true
    m.loadedRev = DataRev_current()
    m.libraryHasItems = invalid
    m.requestSeq = m.requestSeq + 1
    if m.mode = "collections" and m.drill = invalid then
        Api_get("/api/v2/library/" + Str_urlEncode(Str_orEmpty(prm("libraryId"))) + "/collections", invalid, "onCollections", { seq: m.requestSeq })
    else if isGroupsMode() and m.drill = invalid then
        requestGroups("")
    else
        if m.mode = "genres" and m.facets = invalid then loadFacets()
        requestPage("")
    end if
end sub

function sortWire() as string
    if m.sortField = "" then return ""
    if m.sortDesc then return "-" + m.sortField
    return m.sortField
end function

function filtersActive() as boolean
    return m.genre <> "" or LibF_activeCount(m.facetSel) > 0
end function

' Sends page 1 (cursor "") or the next page. Same query every time, only the cursor changes.
sub requestPage(cursor as string)
    ctx = { seq: m.requestSeq, cursor: cursor }
    if m.refillIndex <> invalid then ctx.refill = m.refillIndex
    if m.mode = "history" then
        q = { limit: 40, image_size: "medium" }
        if cursor <> "" then q.cursor = cursor
        Api_get("/api/v2/history", q, "onPage", ctx)
        return
    end if
    q = Artwork_query({ limit: 60, image_size: "medium" }, "browse", Theme_posterScale())
    if m.drill <> invalid and m.drill.kind = "collection" then
        q.source = "library_collection"
        q.collection_id = m.drill.collectionId
        q.library_id = Str_orEmpty(prm("libraryId"))
    else if m.mode = "favorites" or m.mode = "watchlist" then
        q.source = m.mode
    else if m.mode = "collection" then
        ' A collection page opened from a row of collections (CollectionRows.brs): a personal
        ' collection reads user_collection; from Home no library_id, so every member shows.
        q.source = CollRows_catalogSource(prm("collectionKind"))
        q.collection_id = Str_orEmpty(prm("collectionId"))
        if not Str_isEmpty(prm("libraryId")) then q.library_id = prm("libraryId")
    else if m.mode = "person" then
        q.source = "person"
        q.person_id = Str_orEmpty(prm("personId"))
        if m.sortField = "title" and not m.sortDesc and m.cards.Count() = 0 and cursor = "" and m.userSorted <> true then
            m.sortField = "year"
            m.sortDesc = true
            updateSortPill()
        end if
    else if m.mode = "section" then
        ' A row's full page ("Explore all", Silo Android #688): the section in its own order. The
        ' section source takes no sort or type overlay; a mixed library's Movies / Series view is
        ' filtered here (Section_pageCards).
        q.source = "section"
        q.section_id = Str_orEmpty(prm("sectionId"))
        q.scope = Str_orEmpty(prm("scope", "home"))
        if q.scope = "library" and not Str_isEmpty(prm("libraryId")) then q.library_id = prm("libraryId")
        q.limit = 50
        if cursor <> "" then q.cursor = cursor
        Api_get("/api/v2/catalog", q, "onPage", ctx)
        return
    else
        src = Str_orEmpty(prm("source"))
        if src = "" then src = "query"
        q.source = src
        if not Str_isEmpty(prm("libraryId")) then q.library_id = prm("libraryId")
        ' No group=box_set (Silo Android #796): the server dropped box_set from the catalog group enum
        ' and answers it with 422, so a library grid lists a collection's movies as titles. Box sets
        ' stay reachable from Search and a movie page's box set row.
    end if
    mt = Str_orEmpty(prm("mediaType"))
    if mt <> "" then q["type"] = mt
    if not Str_isEmpty(prm("query")) then q.q = prm("query")
    if m.namePrefix <> "" and railAvailable() then q.name_prefix = m.namePrefix
    sw = sortWire()
    if sw <> "" then q.sort = sw
    if cursor <> "" then q.cursor = cursor

    ' Structured rules go through POST /api/v2/catalog/query (TvLibraryDetailViewModel: a chosen
    ' author / series is the rule {field, op: "is", value: name}; filters add their own groups).
    groups = []
    if inGroupDrill() then groups.Push({ match: "all", rules: [{ field: m.drill.field, op: "is", value: m.drill.name }] })
    if m.genre <> "" then groups.Push({ match: "any", rules: [{ field: "genre", op: "contains", value: m.genre }] })
    facetGroups = LibF_groups(m.facetSel, isAudiobookLibrary())
    groups.Append(facetGroups)
    if groups.Count() > 0 then
        body = q
        body.groups = groups
        ' Match any combines the panel's facets with OR (one group per facet; values inside a facet
        ' are always OR'd). A drill or chip group must hold too, so "any" is sent only without one.
        if not m.matchAll and facetGroups.Count() > 1 and groups.Count() = facetGroups.Count() then body.match = "any"
        ' Artwork parameters ride the query string, not the CatalogQuery body.
        query = Artwork_query({ image_size: "medium" }, "browse", Theme_posterScale())
        for each k in query
            body.Delete(k)
        end for
        Api_call({ method: "POST", path: "/api/v2/catalog/query", query: query, body: body, context: ctx }, "onPage")
    else
        Api_get("/api/v2/catalog", q, "onPage", ctx)
    end if
end sub

' The watch-status filter as a catalog rule. Flag rules carry JSON booleans: the server answers
' 500 to "true"/"false" strings (Silo Android #702; the Apple clients send booleans too).
function Library_watchRule(ws as string) as object
    return LibF_watchRule(ws)
end function

' An audiobook library offers Author / Narrator / Series facets instead of the video ones.
function isAudiobookLibrary() as boolean
    return LCase(Str_orEmpty(prm("mode"))) = "audiobooks"
end function

sub checkLibraryHasItems()
    m.spinner.visible = true
    q = { source: "query", limit: 1, skip_total: "true" }
    if not Str_isEmpty(prm("libraryId")) then q.library_id = prm("libraryId")
    mt = Str_orEmpty(prm("mediaType"))
    if mt <> "" then q["type"] = mt
    Api_get("/api/v2/catalog", q, "onLibraryHasItems", { seq: m.requestSeq })
end sub

sub onLibraryHasItems(event as object)
    resp = Api_result(event)
    if resp.context = invalid or resp.context.seq <> m.requestSeq then return
    m.spinner.visible = false
    ' Unknown when the check fails: the filter message stays.
    m.libraryHasItems = invalid
    if resp.ok and Type(resp.data) = "roAssociativeArray" then m.libraryHasItems = Arr_or(resp.data.items).Count() > 0
    showEmpty()
end sub

' Reads the page cursor out of a catalog-style response and updates hasMore / nextCursor.
sub readPaging(data as object)
    m.hasMore = false
    m.nextCursor = ""
    if data = invalid then return
    page = data.page
    if page <> invalid and page.has_more = true and not Str_isEmpty(page.next_cursor) then
        m.hasMore = true
        m.nextCursor = page.next_cursor
    end if
end sub

' kind: what is counted ("titles", "authors", "series"); each has its own TxP forms, written out so
' tools/i18n_build.py finds the pairs (some languages need more plural forms).
sub showCount(data as object, kind as string)
    if data = invalid or data.total = invalid then return
    n = Int(Content_num(data.total))
    if kind = "authors" then
        txt = TxP("1 author", "{0} authors", n, true)
    else if kind = "series" then
        txt = TxP("1 series", "{0} series", n, true)
    else
        txt = TxP("1 title", "{0} titles", n, true)
    end if
    if data.total_exact = false then txt = TxF("About {0}", [txt])
    m.countLabel.text = txt
    m.countLabel.visible = n > 0
end sub

sub onPage(event as object)
    resp = Api_result(event)
    ctx = resp.context
    if ctx = invalid or ctx.seq <> m.requestSeq then return
    if ctx.refill <> invalid then
        onRefill(ctx.refill, resp)
        return
    end if
    isMore = ctx.cursor <> ""
    m.loading = false
    m.loadingMore = false
    m.spinner.visible = false
    if not resp.ok then
        if m.mode = "section" and Int(Num_or(resp.status, 0)) = 404 then
            ' The row was removed, hidden, or is no longer visible to this profile.
            showSectionGone()
        else if isMore and m.cards.Count() > 0 then
            moreFailed(resp)
        else
            ' (A row's page that was still reading past filtered-out pages has nothing drawn.)
            showError(Api_errorText(resp))
        end if
        return
    end if
    if isMore then m.moreFailures = 0
    data = resp.data
    items = []
    if data <> invalid then items = Arr_or(data.items)
    readPaging(data)
    if m.mode = "section" then
        m.loaded = true
        seen = {}
        if isMore then seen = m.sectionSeen
        items = Section_pageCards(items, Str_orEmpty(prm("mediaType")), seen)
        m.sectionSeen = seen
        ' A Movies / Series view can filter a whole page away: read on until a card matches or
        ' the row ends, since the grid only pages when focus nears its end.
        if items.Count() = 0 and m.hasMore and m.nextCursor <> ctx.cursor then
            if not isMore then m.loading = true else m.loadingMore = true
            m.spinner.visible = not isMore
            requestPage(m.nextCursor)
            return
        end if
    end if
    ' A group drill keeps the group's own "3 books · 2h" line; a row's page shows none (its total
    ' would count cards a Movies / Series view hides).
    if not isMore and not inGroupDrill() and m.mode <> "section" then showCount(data, "titles")
    if isMore then
        start = m.cards.Count()
        appendCards(items)
        if m.win <> invalid then
            GridWindow_added(m.win, start, items.Count(), ctx.cursor)
            trimGrid()
        end if
    else
        m.loaded = true
        setCards(items)
        ' A row's page filters cards client-side, so its pages cannot be read again one for one.
        if m.mode <> "section" and items.Count() > 0 then
            m.win = GridWindow_new()
            GridWindow_added(m.win, 0, items.Count(), "")
        end if
    end if
    continueRefresh()
end sub

' ---------- Bounded grid (GridWindow.brs, MemoryPolicy.brs) ----------
' The grid keeps a cell for every title read so far, but only Memory_gridPages() pages hold their
' cards; the rest show default artwork until focus comes back within reach and the page is read
' again with its own cursor.

function gridReach() as integer
    cols = Int(Num_or(m.grid.numColumns, 1))
    if cols < 1 then cols = 1
    return Memory_prefetchRows(Memory_currentLevel(), Memory_isLowEnd()) * cols
end function

sub trimGrid()
    if m.win = invalid or m.grid.content = invalid then return
    budget = Memory_gridPages(Memory_currentLevel(), Memory_isLowEnd())
    dropped = GridWindow_toDrop(m.win, m.grid.itemFocused, gridReach(), budget)
    if dropped.Count() = 0 then return
    for each pidx in dropped
        pg = m.win.pages[pidx]
        for i = pg.start to pg.start + pg.size - 1
            if i < m.cards.Count() then m.cards[i] = invalid
            node = m.grid.content.getChild(i)
            if node <> invalid then blankCard(node)
        end for
    end for
    Diag_log(Diag_join(["[siku-memory] library pages dropped=", dropped.Count(), " kept=", GridWindow_loadedCount(m.win), " budget=", budget]))
end sub

' An emptied cell: no data, no artwork (MediaCardItem draws the default artwork).
sub blankCard(node as object)
    node.raw = {}
    node.contentId = ""
    node.title = ""
    node.subtitle = ""
    node.description = ""
    node.HDPosterUrl = ""
    node.backdropUrl = ""
    node.logoUrl = ""
    node.progress = 0.0
    node.watched = false
    node.overlayData = {}
    node.overlayKey = ""
    node.remaining = 0
end sub

' Reads an emptied page again with the cursor it was first read with.
sub refillPage(index as integer)
    pg = m.win.pages[index]
    m.loadingMore = true
    Diag_log(Diag_join(["[siku-memory] library page reread page=", index, " items=", pg.size]))
    ' requestPage only ever reads with the query the grid was built with; the context marks the page.
    m.refillIndex = index
    requestPage(pg.cursor)
    m.refillIndex = invalid
end sub

sub onRefill(index as integer, resp as object)
    m.loadingMore = false
    if m.win = invalid or index >= m.win.pages.Count() or m.grid.content = invalid then return
    if not resp.ok then
        ' Quietly wait before the next try; the cells keep their default artwork meanwhile.
        m.moreFailures = m.moreFailures + 1
        m.moreRetryAt = Time_nowSeconds() + Library_moreRetryDelay(m.moreFailures)
        return
    end if
    m.moreFailures = 0
    items = []
    if Type(resp.data) = "roAssociativeArray" then items = Arr_or(resp.data.items)
    pg = m.win.pages[index]
    n = pg.size
    if items.Count() < n then n = items.Count()
    for i = 0 to n - 1
        k = pg.start + i
        node = m.grid.content.getChild(k)
        if node <> invalid then
            Content_fillCard(node, items[i], m.cardStyle)
            if k < m.cards.Count() then m.cards[k] = items[i]
        end if
    end for
    GridWindow_reloaded(m.win, index)
    trimGrid()
end sub

sub setCards(items as object)
    m.cards = items
    m.loadedAt = Time_nowSeconds()
    if items.Count() = 0 then
        ' Browse narrowed by a filter or a letter: one unfiltered item (within a mixed library's
        ' Movies / Series type) tells an empty library from filters that match nothing (#472).
        ' The spinner stays up meanwhile, so the wrong message never flashes.
        if m.mode = "browse" and m.drill = invalid and (filtersActive() or (m.namePrefix <> "" and railAvailable())) then
            checkLibraryHasItems()
            return
        end if
        m.libraryHasItems = invalid
        showEmpty()
        return
    end if
    m.status.visible = false
    m.grid.content = Content_grid(items, m.cardStyle, m.insetX, m.insetY)
    Fresh_watchArt(m.grid.content, "onArtworkFailed")
    prefetchOverlays()
    m.grid.visible = true
    if m.top.hasFocus() then m.grid.setFocus(true)
end sub

' ---------- Expired artwork (Freshness.brs) ----------

' A card image failed: when the answer is old enough for its signatures to have run out, read the
' grid again.
sub onArtworkFailed()
    now = Time_nowSeconds()
    if m.loading or m.loadingMore or not Fresh_artReloadDue(m.loadedAt, m.artReloadAt, now) then return
    m.artReloadAt = now
    refreshInPlace("image-failed")
end sub

' Reads the grid again from its first page, then on (up to Library_refreshPageLimit() pages) until
' the card that had focus is loaded again, and puts focus back on it.
sub refreshInPlace(reason as string)
    Fresh_log("library", reason, m.loadedAt)
    target = m.grid.itemFocused
    if target = invalid or target < 0 then target = 0
    hadFocus = m.grid.hasFocus()
    reload()
    m.refresh = { target: target, pages: 1, focus: hadFocus }
end sub

function Library_refreshPageLimit() as integer
    return 10
end function

' After a page lands during refreshInPlace: read the next page, or restore the focus.
sub continueRefresh()
    r = m.refresh
    if r = invalid then return
    if m.cards.Count() > r.target or not m.hasMore or r.pages >= Library_refreshPageLimit() or m.grid.content = invalid then
        m.refresh = invalid
        n = m.cards.Count()
        if n = 0 or m.grid.content = invalid then return
        idx = r.target
        if idx > n - 1 then idx = n - 1
        if idx > 0 then m.grid.jumpToItem = idx
        if r.focus then m.grid.setFocus(true)
        return
    end if
    r.pages = r.pages + 1
    m.loadingMore = true
    if isGroupsMode() and m.drill = invalid then
        requestGroups(m.nextCursor)
    else
        requestPage(m.nextCursor)
    end if
end sub

sub appendCards(items as object)
    if m.grid.content = invalid then
        setCards(items)
        return
    end if
    m.cards.Append(items)
    Content_appendCards(m.grid.content, items, m.cardStyle, m.insetX, m.insetY)
    prefetchOverlays()
end sub

sub onCardOverlays()
    m.overlayRev = CardOverlay_revision()
    prefetchOverlays()
    CardOverlay_refresh(m.grid.content)
end sub

' Asks ahead for the grid's card overlay images (posters; square cards carry none). Cards already
' asked for are skipped by the Task.
sub prefetchOverlays()
    if m.grid.content = invalid or m.cardStyle <> "poster" then return
    w = m.grid.itemSize[0] - 2 * m.insetX
    CardOverlay_prefetch(m.grid.content, m.cardStyle, Int(w), Int(w * 3 / 2))
end sub

' A failed "load more": say so once per attempt and wait before the grid asks again, so moving
' along the last rows does not re-request and toast on every key press.
sub moreFailed(resp as object)
    m.refresh = invalid
    m.global.toast = TxF("Couldn't load more. {0}", [Api_errorText(resp)])
    m.hasMore = true
    m.moreFailures = m.moreFailures + 1
    m.moreRetryAt = Time_nowSeconds() + Library_moreRetryDelay(m.moreFailures)
end sub

' Seconds before the next automatic "load more" after `failures` failed ones in a row: 5, 10,
' 20, 40, then 60.
function Library_moreRetryDelay(failures as integer) as integer
    if failures <= 0 then return 0
    d = 5
    for i = 2 to failures
        d = d * 2
        if d >= 60 then return 60
    end for
    return d
end function

' ---------- Audiobook groups (Authors / Series) ----------

' GET /api/v2/catalog/audiobook-groups?library_id=&group_by=author|series&sort=name&limit=&cursor=
sub requestGroups(cursor as string)
    q = { library_id: Str_orEmpty(prm("libraryId")), group_by: groupBy(), sort: "name", limit: 60, image_size: "medium" }
    if cursor <> "" then q.cursor = cursor
    Api_get("/api/v2/catalog/audiobook-groups", q, "onGroups", { seq: m.requestSeq, cursor: cursor })
end sub

sub onGroups(event as object)
    resp = Api_result(event)
    ctx = resp.context
    if ctx = invalid or ctx.seq <> m.requestSeq then return
    isMore = ctx.cursor <> ""
    m.loading = false
    m.loadingMore = false
    m.spinner.visible = false
    if not resp.ok then
        if isMore then
            moreFailed(resp)
        else
            showError(Api_errorText(resp))
        end if
        return
    end if
    if isMore then m.moreFailures = 0
    data = resp.data
    cards = []
    if data <> invalid then
        gb = groupBy()
        for each g in Arr_or(data.items)
            if g <> invalid and not Str_isEmpty(g.name) then cards.Push(Content_groupCard(g, gb))
        end for
    end if
    readPaging(data)
    if not isMore then
        if m.mode = "authors" then
            showCount(data, "authors")
        else
            showCount(data, "series")
        end if
    end if
    if isMore then
        appendCards(cards)
    else
        m.loaded = true
        setCards(cards)
    end if
    continueRefresh()
end sub

' OK on a group card: show the group's books (Back / "All Authors" returns to the groups).
sub enterGroup(card as object)
    g = card.group
    if g = invalid then g = { name: card.title }
    name = Str_orEmpty(card.title)
    m.drill = { kind: "group", field: groupBy(), name: name, title: name, subtitle: Content_groupSubtitle(g) }
    saveParentGrid()
    m.sortField = "title"
    m.sortDesc = false
    if m.mode = "authors" then m.backPill.text = Tx("All Authors") else m.backPill.text = Tx("All Series")
    m.countLabel.text = m.drill.subtitle
    m.countLabel.visible = m.drill.subtitle <> ""
    layoutPage()
    reload()
    m.top.setFocus(true)
end sub

sub saveParentGrid()
    m.parent = { cards: m.cards, win: m.win, content: m.grid.content, index: m.grid.itemFocused, hasMore: m.hasMore, cursor: m.nextCursor, countText: m.countLabel.text, countVisible: m.countLabel.visible }
end sub

sub onBackPill()
    leaveDrill()
end sub

' Back from a drill (a collection's items, a group's books) to the list it came from.
function leaveDrill() as boolean
    if m.drill = invalid then return false
    m.drill = invalid
    m.requestSeq = m.requestSeq + 1
    m.loading = false
    m.loadingMore = false
    m.spinner.visible = false
    m.status.visible = false
    m.countLabel.visible = false
    layoutPage()
    parent = m.parent
    m.parent = invalid
    if parent = invalid then
        reload()
        return true
    end if
    m.cards = parent.cards
    m.win = parent.win
    m.grid.content = parent.content
    m.grid.visible = true
    m.countLabel.text = Str_orEmpty(parent.countText)
    m.countLabel.visible = parent.countVisible = true
    m.hasMore = parent.hasMore = true
    m.moreFailures = 0
    m.nextCursor = Str_orEmpty(parent.cursor)
    m.loaded = true
    m.grid.setFocus(true)
    if parent.index <> invalid and parent.index >= 0 then m.grid.jumpToItem = parent.index
    return true
end function

' ---------- Collections ----------

sub onCollections(event as object)
    resp = Api_result(event)
    ctx = resp.context
    if ctx = invalid or ctx.seq <> m.requestSeq then return
    m.loading = false
    m.spinner.visible = false
    if not resp.ok then
        showError(Api_errorText(resp))
        return
    end if
    data = resp.data
    seen = {}
    cards = []
    lists = []
    if data <> invalid then
        lists.Push(Arr_or(data.collections))
        for each g in Arr_or(data.groups)
            lists.Push(Arr_or(g.collections))
        end for
        if data.ungrouped <> invalid then lists.Push(Arr_or(data.ungrouped.collections))
    end if
    for each lst in lists
        for each c in lst
            cid = Str_orEmpty(c.id)
            if cid <> "" and not seen.DoesExist(cid) then
                seen[cid] = true
                cards.Push(Content_collectionCard(c))
            end if
        end for
    end for
    m.loaded = true
    m.cards = cards
    if cards.Count() = 0 then
        showEmpty()
        return
    end if
    m.status.visible = false
    root = CreateObject("roSGNode", "ContentNode")
    for each c in cards
        node = Content_cardNode(c, m.cardStyle)
        node.cardInsetX = m.insetX
        node.cardInsetY = m.insetY
        root.appendChild(node)
    end for
    m.grid.content = root
    m.grid.visible = true
    if m.top.hasFocus() then m.grid.setFocus(true)
end sub

' ---------- Status ----------

sub showError(msg as string)
    m.refresh = invalid
    m.grid.visible = false
    m.status.visible = true
    m.statusTitle.text = Tx("Something went wrong")
    m.statusBody.text = msg
    m.retryAction = "retry"
    m.retryBtn.text = Tx("Retry")
    m.retryBtn.visible = true
    ' Retry resends the same query, so a saved filter the server rejects would keep Browse failing
    ' after every restart: offer to clear the filters here too (keeps the sort).
    m.errClearBtn.visible = m.mode = "browse" and filtersActive()
    if m.errClearBtn.visible then
        w = m.retryBtn.width + 20 + m.errClearBtn.width
        m.retryBtn.translation = [(1920 - w) / 2, 600]
        m.errClearBtn.translation = [(1920 - w) / 2 + m.retryBtn.width + 20, 600]
    else
        m.retryBtn.translation = [(1920 - m.retryBtn.width) / 2, 600]
    end if
    if m.top.hasFocus() or m.grid.hasFocus() then m.retryBtn.setFocus(true)
end sub

sub showEmpty()
    m.grid.visible = false
    m.status.visible = true
    m.retryBtn.visible = false
    m.errClearBtn.visible = false
    body = ""
    if m.mode = "favorites" then
        title = Tx("No favorites yet")
        body = Tx("Titles you favorite will show up here.")
    else if m.mode = "watchlist" then
        title = Tx("Your watchlist is empty")
        body = Tx("Add titles to your watchlist to find them here.")
    else if m.mode = "history" then
        title = Tx("No watch history yet")
        body = Tx("Things you watch will show up here.")
    else if m.mode = "collections" and m.drill = invalid then
        title = Tx("No collections")
        body = Tx("This library has no collections yet.")
    else if isGroupsMode() and m.drill = invalid then
        if m.mode = "authors" then title = Tx("No audiobook authors found.") else title = Tx("No audiobook series found.")
        body = ""
    else if collectionPage() and not filtersActive() then
        ' An empty collection: Back returns to the Collections grid ("Back to collections") or, on
        ' a page opened from a row of collections, to Home or Recommended ("Back").
        title = Tx("This collection is empty")
        body = Tx("This collection does not have any items yet.")
        m.retryAction = "back"
        if m.drill <> invalid then m.retryBtn.text = Tx("Back to collections") else m.retryBtn.text = Tx("Back")
        m.retryBtn.visible = true
        m.retryBtn.translation = [(1920 - m.retryBtn.width) / 2, 600]
        Diag_log("[siku-library] empty collection back=" + backTarget())
    else if m.mode = "section" then
        title = Tx("This row has no titles right now.")
        body = ""
    else if m.mode = "browse" and m.libraryHasItems = false then
        title = Tx("No titles found")
        body = Tx("This library is empty.")
    else if m.namePrefix <> "" and railAvailable() then
        title = Tx("No titles match")
        body = Tx("Try another letter.")
    else if filtersActive() then
        title = Tx("No titles match")
        body = Tx("Try clearing a filter.")
    else
        title = Tx("No titles found")
        body = Tx("This library is empty.")
    end if
    m.statusTitle.text = title
    m.statusBody.text = body
    ' An empty collection's Back takes focus from the controls too (they had it while it loaded).
    takeFocus = m.top.hasFocus() or m.grid.hasFocus()
    if m.retryBtn.visible and m.controls.isInFocusChain() then takeFocus = true
    if takeFocus then
        if m.retryBtn.visible then
            m.retryBtn.setFocus(true)
        else if visiblePills().Count() > 0 then
            pills = visiblePills()
            pills[0].setFocus(true)
        else if m.chips.visible and m.chipNodes.Count() > 0 then
            focusChip(m.chipFocus)
        else
            m.top.setFocus(true)
        end if
    end if
end sub

' A collection's page: the Collections grid's drill or a page opened from a row of collections.
function collectionPage() as boolean
    if m.drill <> invalid then return m.drill.kind = "collection"
    return m.mode = "collection"
end function

' Where the empty collection's Back button goes: "collections" (the grid) or "page" (closes it).
function backTarget() as string
    if m.drill <> invalid then return "collections"
    return "page"
end function

' The status button: Retry, or Back on an empty collection.
sub onStatusButton()
    if m.retryAction = "back" then
        m.retryAction = "retry"
        if m.drill <> invalid then
            leaveDrill()
        else
            m.top.close = true
        end if
        return
    end if
    reload()
end sub

' A row's page whose section answered 404: say so, with nothing to retry (TvSectionBrowseScreen).
sub showSectionGone()
    m.grid.visible = false
    m.status.visible = true
    m.retryBtn.visible = false
    m.errClearBtn.visible = false
    m.statusTitle.text = Tx("This row is no longer available.")
    m.statusBody.text = ""
    if m.top.hasFocus() or m.grid.hasFocus() then m.top.setFocus(true)
end sub

' The cards a page of a row's full list adds: those of the Movies / Series view (mediaType, "" for
' every card) not already shown (`seen`, content id -> true, is updated).
function Section_pageCards(items as object, mediaType as string, seen as object) as object
    out = []
    mt = LCase(mediaType)
    for each c in items
        if c <> invalid and Type(c) = "roAssociativeArray" then
            cid = Str_orEmpty(c.content_id)
            if cid = "" then cid = Str_orEmpty(c.id)
            if Section_matchesMediaType(c, mt) and (cid = "" or not seen.DoesExist(cid)) then
                if cid <> "" then seen[cid] = true
                out.Push(c)
            end if
        end if
    end for
    return out
end function

' Whether a card belongs to a mixed library's Movies ("movie") or Series ("series") view
' (HomePage.matchesScope, matchesLibraryMediaScope); every card for "".
function Section_matchesMediaType(card as object, mediaType as string) as boolean
    t = LCase(Str_orEmpty(card.type).Trim())
    if mediaType = "movie" then return t = "movie" or t = "movies" or t = "film"
    if mediaType = "series" then return t = "series" or t = "show" or t = "shows" or t = "tv" or t = "episode"
    return true
end function

' ---------- Grid events ----------

sub onGridFocused()
    ' Card overlay images wait while the viewer moves (CardOverlayKeys.brs).
    CardOverlay_activity()
    idx = m.grid.itemFocused
    trimGrid()
    if m.moreFailures > 0 and Time_nowSeconds() < m.moreRetryAt then return
    if m.loadingMore or m.loading then return
    ' Pages emptied to save memory are read again as focus comes back within reach of them.
    if m.win <> invalid then
        again = GridWindow_toReload(m.win, idx, gridReach())
        if again >= 0 then
            refillPage(again)
            return
        end if
    end if
    ' The next page is asked for 8 rows before the end (5 on a low-memory Roku or under pressure).
    if m.hasMore and idx >= m.cards.Count() - gridReach() then
        m.loadingMore = true
        if isGroupsMode() and m.drill = invalid then
            requestGroups(m.nextCursor)
        else
            requestPage(m.nextCursor)
        end if
    end if
end sub

' OK on a card. MarkupGrid sets itemSelected on the OK *press* and consumes the key, so a long press
' is detected from the OK *release* (LongPress_* in Utils.brs): the selection waits as `pendingSelect`;
' a release within 600 ms opens the detail, the timer firing first opens the card menu.
sub onGridSelected()
    idx = m.grid.itemSelected
    if idx < 0 or idx >= m.cards.Count() then return
    card = m.cards[idx]
    if card = invalid then return ' an emptied cell whose page is being read again
    if m.mode = "collections" and m.drill = invalid then
        m.drill = { kind: "collection", collectionId: Str_orEmpty(card.collection_id), title: Str_orEmpty(card.title) }
        saveParentGrid()
        layoutPage()
        reload()
        m.top.setFocus(true)
        return
    end if
    if isGroupsMode() and m.drill = invalid then
        enterGroup(card)
        return
    end if
    ' A box set card opens its box set at once: it has no card menu to hold OK for.
    if BoxSet_of(card) <> invalid then
        CardActions_openDetail(card)
        return
    end if
    if LongPress_enabled() then
        m.pendingSelect = idx
        m.pressTimer.control = "stop"
        m.pressTimer.control = "start"
    else
        openCard(card)
    end if
end sub

' A title opens in this page's library when it browses one (its grid, or a library row's Explore all
' page); Home's row page, collections and the personal lists open titles without one (LibraryScope.brs).
sub openCard(card as object)
    drillKind = ""
    if m.drill <> invalid then drillKind = Str_orEmpty(m.drill.kind)
    sc = LibScope_libraryPage(m.mode, drillKind, prm("libraryId"), prm("scope", "home"), prm("sectionType"))
    CardActions_openDetail(card, sc.libraryId, sc.origin)
end sub

sub onPressHeld()
    idx = m.pendingSelect
    m.pendingSelect = invalid
    if idx <> invalid then openOptionsFor(idx)
end sub

sub flushPendingSelect()
    m.pressTimer.control = "stop"
    idx = m.pendingSelect
    m.pendingSelect = invalid
    if idx <> invalid and idx >= 0 and idx < m.cards.Count() then
        if m.cards[idx] <> invalid then openCard(m.cards[idx])
    end if
end sub

' ---------- A–Z rail ----------

sub onPrefixSelected()
    prefix = m.rail.prefixSelected
    if prefix = m.namePrefix then return
    m.namePrefix = prefix
    m.rail.selected = prefix
    reload()
end sub

sub onRailExit()
    if m.grid.visible and m.cards.Count() > 0 then
        m.grid.setFocus(true)
    else if visiblePills().Count() > 0 then
        pills = visiblePills()
        pills[0].setFocus(true)
    else
        m.top.setFocus(true)
    end if
end sub

' ---------- Genres chips ----------

sub loadFacets()
    if m.facets <> invalid or m.facetsLoading = true then return
    m.facetsLoading = true
    ' Technical facets (resolution, audio and subtitle languages) are part of the panel (Android TV
    ' reads them with includeTechnical = true); the Genres view needs genres only.
    skip = "false"
    if m.mode = "genres" or isAudiobookLibrary() then skip = "true"
    Api_get("/api/v2/catalog/filters", { library_id: Str_orEmpty(prm("libraryId")), skip_technical: skip }, "onFacets")
end sub

sub buildChips()
    for each old in m.chipNodes
        m.chips.removeChild(old)
    end for
    m.chipNodes = []
    m.chipValues = [""]
    for each v in genreValues()
        m.chipValues.Push(v)
    end for
    x = 0
    for i = 0 to m.chipValues.Count() - 1
        pill = m.chips.createChild("PillButton")
        pill.id = "chip" + i.ToStr()
        pill.height = 56
        pill.fontSize = 24
        pill.padX = 28
        pill.scaleOnFocus = 1.04
        if i = 0 then pill.text = Tx("All") else pill.text = m.chipValues[i]
        pill.selectedState = m.chipValues[i] = m.genre
        pill.translation = [x, 0]
        pill.observeField("buttonSelected", "onChipSelected")
        x = x + pill.width + 16
        m.chipNodes.Push(pill)
    end for
    if m.chipFocus >= m.chipNodes.Count() then m.chipFocus = 0
end sub

function focusedChipIndex() as integer
    for i = 0 to m.chipNodes.Count() - 1
        if m.chipNodes[i].hasFocus() then return i
    end for
    return -1
end function

' Focuses chip i and scrolls the line so it stays inside the 1780 px content width.
sub focusChip(i as integer)
    if i < 0 or i >= m.chipNodes.Count() then return
    m.chipFocus = i
    pill = m.chipNodes[i]
    px = pill.translation[0]
    shift = 0
    if px + pill.width > 1780 then shift = px + pill.width - 1780
    m.chips.translation = [80 - shift, m.chips.translation[1]]
    pill.setFocus(true)
end sub

sub onChipSelected(event as object)
    node = event.getRoSGNode()
    idx = -1
    for i = 0 to m.chipNodes.Count() - 1
        if m.chipNodes[i].isSameNode(node) then idx = i
    end for
    if idx < 0 then return
    m.genre = m.chipValues[idx]
    for i = 0 to m.chipNodes.Count() - 1
        m.chipNodes[i].selectedState = i = idx
    end for
    reload()
end sub

' ---------- Sort ----------

' The relevance of this page's sort list: favorites and watchlist list every field, a person's
' titles the fields that order movies and series alike, everything else follows the library.
function sortRelevance() as string
    if m.mode = "favorites" or m.mode = "watchlist" then return "any"
    if m.mode = "person" then return "video"
    return CatalogSort_relevance(prm("mode"), prm("mediaType"))
end function

' Personal lists and collections resolve without a viewer's history: no Progress / Date Viewed / Plays.
function sortIncludesPersonalized() as boolean
    if m.mode = "favorites" or m.mode = "watchlist" or m.mode = "collection" then return false
    if m.drill <> invalid and m.drill.kind = "collection" then return false
    return true
end function

function sortOptions() as object
    return CatalogSort_options(sortRelevance(), sortIncludesPersonalized(), m.ratingSources, m.sortField)
end function

function sortOption(id as string) as dynamic
    if id = "" then return invalid
    for each o in sortOptions()
        if o.id = id then return o
    end for
    return invalid
end function

function directionLabel() as string
    f = m.sortField
    if f = "" then return Tx("Default")
    return CatalogSort_directionLabel(f, m.sortDesc)
end function

' Reads the server's shown rating sources once per server and profile (the RT sorts).
sub requestRatingSources()
    if m.ratingSources <> invalid or m.ratingRequested = true then return
    m.ratingSources = CatalogSort_cachedSources()
    if m.ratingSources <> invalid then return
    m.ratingRequested = CatalogSort_requestSources("onRatingSources")
end sub

sub onRatingSources(event as object)
    sources = CatalogSort_storeSources(Api_result(event))
    if sources = invalid then return
    m.ratingSources = sources
    ' The RT rows can land while the panel is open: rebuild it with the focus kept on its sort.
    if m.sortPanel.visible then renderSortPanel(true)
end sub

sub updateSortPill()
    o = sortOption(m.sortField)
    if o = invalid then
        lbl = Tx("Recently Saved")
        if m.mode = "collection" or (m.drill <> invalid and m.drill.kind = "collection") then lbl = Tx("Collection Order")
    else
        lbl = o.label
    end if
    m.sortPill.text = TxF("Sort · {0} · {1}", [lbl, directionLabel()])
    m.clearPill.visible = filtersActive() and m.mode = "browse"
    if filtersActive() then
        n = LibF_activeCount(m.facetSel)
        if m.genre <> "" then n = n + 1
        m.filterPill.text = TxF("Filter · {0}", [n])
        m.filterPill.selectedState = true
    else
        m.filterPill.text = Tx("Filter")
        m.filterPill.selectedState = false
    end if
    layoutPills()
end sub

sub openSortPanel()
    requestRatingSources()
    renderSortPanel(false)
    m.sortPanel.translation = [80 + m.sortPill.translation[0], m.controls.translation[1] + 64]
    m.sortPanel.visible = true
    m.sortPanel.setFocus(true)
end sub

' Fills the sort panel. keepFocus: the focus stays on the sort it was on (rows came or went);
' otherwise it opens on the current sort, as Android TV's panel does.
sub renderSortPanel(keepFocus as boolean)
    focusId = ""
    if keepFocus then
        old = m.sortPanel.rows
        fi = m.sortPanel.focusIndex
        if old <> invalid and fi >= 0 and fi < old.Count() then focusId = Str_orEmpty(old[fi].id)
    end if
    rows = []
    personal = m.mode = "favorites" or m.mode = "watchlist"
    collectionLike = m.mode = "collection" or (m.drill <> invalid and m.drill.kind = "collection")
    if personal then rows.Push({ id: "__list", label: Tx("Recently Saved"), trailing: trailingFor("") })
    if collectionLike then rows.Push({ id: "__list", label: Tx("Collection Order"), trailing: trailingFor("") })
    for each o in sortOptions()
        rows.Push({ id: o.id, label: o.label, trailing: trailingFor(o.id), "sub": subFor(o.id) })
    end for
    if not keepFocus then
        focusId = m.sortField
        if focusId = "" then focusId = "__list"
    end if
    idx = 0
    for i = 0 to rows.Count() - 1
        if rows[i].id = focusId then idx = i
    end for
    m.sortPanel.header = I18n_upper(Tx("Sort by"))
    m.sortPanel.footer = Tx("Press again to flip the direction · Menu closes")
    ' A series library lists up to 17 sorts: the panel shows 9 at a time and scrolls with the focus.
    m.sortPanel.maxRows = 9
    m.sortPanel.width = 600
    m.sortPanel.focusIndex = idx
    m.sortPanel.rows = rows
end sub

function trailingFor(id as string) as string
    if id = m.sortField then return "check"
    return ""
end function

function subFor(id as string) as string
    if id = m.sortField then return directionLabel()
    return ""
end function

sub onSortChosen()
    id = m.sortPanel.rowSelected
    m.userSorted = true
    if id = "__list" then
        m.sortField = ""
        m.sortDesc = false
    else if id = m.sortField then
        m.sortDesc = not m.sortDesc
    else
        m.sortField = id
        o = sortOption(id)
        m.sortDesc = o <> invalid and o.defaultDesc = true
    end if
    ' The A–Z jump only applies to the title order (TvLibraryDetailScreen hides the rail otherwise).
    if m.sortField <> "title" then m.namePrefix = ""
    saveBrowseState()
    closePanels()
    updateSortPill()
    updateRail()
    reload()
end sub

' ---------- Filter ----------
' Android TV's two-level panel (TvLibraryBrowseControls): the facets with their selection, Match
' all / any, Preserve, Reset and Done; Right (or OK) opens a facet's values, where OK toggles a value
' (several per facet; Watch Status one). Changes are a draft applied when the panel closes.

sub openFilterPanel()
    loadFacets()
    m.draftSel = LibF_copy(m.facetSel)
    m.draftMatch = m.matchAll
    m.filterPanel.header = I18n_upper(Tx("Filter by"))
    m.filterPanel.footer = Tx("→ picks values · Back applies")
    m.filterPanel.maxRows = 9 ' ends above the title-safe bottom edge
    m.filterPanel.focusIndex = 0
    renderFilterMain()
    m.filterPanel.translation = [80 + m.filterPill.translation[0], m.controls.translation[1] + 64]
    m.filterPanel.visible = true
    m.filterFly.visible = false
    m.flyActive = false
    m.filterPanel.setFocus(true)
    facets = filterFacets()
    if facets.Count() > 0 then showFlyFor(facets[0].id)
end sub

function filterFacets() as object
    return LibF_available(isAudiobookLibrary(), m.facets, m.draftSel)
end function

function filterFacetDef(id as string) as dynamic
    for each d in LibF_facets(isAudiobookLibrary())
        if d.id = id then return d
    end for
    return invalid
end function

sub renderFilterMain()
    rows = []
    for each d in filterFacets()
        rows.Push({ id: "facet:" + d.id, label: d.label, trailing: "chevron", "sub": LibF_summary(d, m.draftSel, m.facets) })
    end for
    if m.facets = invalid and m.facetsLoading = true then rows.Push({ id: "", label: Tx("Loading filters…") })
    rows.Push({ id: "-" })
    rows.Push({ id: "match_all", label: Tx("Match all selected filters"), trailing: checkIf(m.draftMatch) })
    rows.Push({ id: "match_any", label: Tx("Match any selected filter"), trailing: checkIf(not m.draftMatch) })
    rows.Push({ id: "-" })
    rows.Push({ id: "preserve", label: Tx("Preserve sort & filters"), trailing: checkIf(preserveFilters()) })
    rows.Push({ id: "reset", label: Tx("Reset filters") })
    rows.Push({ id: "done", label: Tx("Done") })
    idx = m.filterPanel.focusIndex
    m.filterPanel.rows = rows
    if idx >= 0 and idx < rows.Count() then m.filterPanel.focusIndex = idx
end sub

sub onFacets(event as object)
    resp = Api_result(event)
    m.facetsLoading = false
    if resp.ok and resp.data <> invalid then
        m.facets = resp.data
    else
        m.facets = { genres: [] }
    end if
    if m.filterPanel.visible then
        renderFilterMain()
        if m.filterFacet <> "" then showFlyFor(m.filterFacet)
    end if
    if m.mode = "genres" then
        hadFocus = focusedChipIndex() >= 0
        buildChips()
        if hadFocus then focusChip(m.chipFocus)
    end if
end sub

function genreValues() as object
    if m.facets = invalid then return []
    return LibF_values(m.facets.genres)
end function

sub onFilterMainFocused()
    i = m.filterPanel.rowFocused
    rows = m.filterPanel.rows
    if i < 0 or i >= rows.Count() then return
    id = Str_orEmpty(rows[i].id)
    if Left(id, 6) = "facet:" then
        showFlyFor(Mid(id, 7))
    else
        m.filterFly.visible = false
        m.filterFacet = ""
    end if
end sub

sub showFlyFor(facet as string)
    def = filterFacetDef(facet)
    if def = invalid then return
    keep = -1
    if m.filterFacet = facet then keep = m.filterFly.focusIndex
    m.filterFacet = facet
    rows = []
    opts = LibF_options(def, m.facets)
    if opts.Count() = 0 then
        if m.facetsLoading = true then
            rows.Push({ id: "", label: Tx("Loading…") })
        else
            rows.Push({ id: "", label: Tx("No values") })
        end if
    else
        rows.Push({ id: "__clear", label: Tx("Any"), trailing: checkIf(LibF_selected(m.draftSel, facet).Count() = 0) })
        for each o in opts
            rows.Push({ id: "v:" + o.id, label: o.label, trailing: checkIf(LibF_isSelected(m.draftSel, facet, o.id)) })
        end for
    end if
    m.filterFly.header = I18n_upper(def.label)
    m.filterFly.footer = ""
    m.filterFly.maxRows = 10
    m.filterFly.rows = rows
    if keep >= 0 and keep < rows.Count() then m.filterFly.focusIndex = keep else m.filterFly.focusIndex = 0
    m.filterFly.translation = [m.filterPanel.translation[0] + 460 + 12, m.filterPanel.translation[1]]
    m.filterFly.visible = true
end sub

function checkIf(cond as boolean) as string
    if cond then return "check"
    return ""
end function

sub onFilterMainChosen()
    id = m.filterPanel.rowSelected
    if Left(id, 6) = "facet:" then
        enterFilterFly()
    else if id = "match_all" or id = "match_any" then
        m.draftMatch = id = "match_all"
        renderFilterMain()
    else if id = "preserve" then
        ' Takes effect at once rather than on Done (tvOS preserveRow).
        setPreserveFilters(not preserveFilters())
        renderFilterMain()
    else if id = "reset" then
        m.draftSel = {}
        m.draftMatch = true
        renderFilterMain()
        if m.filterFacet <> "" then showFlyFor(m.filterFacet)
    else if id = "done" then
        closePanels()
    end if
end sub

sub enterFilterFly()
    if not m.filterFly.visible then return
    m.flyActive = true
    m.filterFly.setFocus(true)
end sub

sub leaveFilterFly()
    m.flyActive = false
    m.filterPanel.setFocus(true)
end sub

' OK on a value toggles it in the draft (Watch Status keeps one); the panel stays open.
sub onFilterValueChosen()
    id = m.filterFly.rowSelected
    if id = "" or m.filterFacet = "" then return
    if id = "__clear" then
        m.draftSel = LibF_clear(m.draftSel, m.filterFacet)
    else if Left(id, 2) = "v:" then
        m.draftSel = LibF_toggle(m.draftSel, m.filterFacet, Mid(id, 3))
    end if
    showFlyFor(m.filterFacet)
    renderFilterMain()
end sub

' The panel closed: apply the draft when it differs from what the grid shows.
sub commitFilterDraft()
    if FormatJson(LibF_copy(m.draftSel)) = FormatJson(LibF_copy(m.facetSel)) and m.draftMatch = m.matchAll then return
    m.facetSel = LibF_copy(m.draftSel)
    m.matchAll = m.draftMatch
    print "[siku-library] filters applied facets="; LibF_activeCount(m.facetSel); " match="; m.matchAll
    saveBrowseState()
    updateSortPill()
    reload()
end sub

sub clearFilters()
    m.genre = ""
    m.facetSel = {}
    m.matchAll = true
    saveBrowseState()
    updateSortPill()
    m.sortPill.setFocus(true)
    reload()
end sub

sub closePanels()
    wasSort = m.sortPanel.visible
    wasFilter = m.filterPanel.visible
    m.sortPanel.visible = false
    m.filterPanel.visible = false
    m.filterFly.visible = false
    m.flyActive = false
    if wasSort then m.sortPill.setFocus(true) else m.filterPill.setFocus(true)
    if wasFilter then
        m.filterFacet = ""
        commitFilterDraft()
    end if
end sub

function panelsOpen() as boolean
    return m.sortPanel.visible or m.filterPanel.visible
end function

' ---------- Shuffle (shuffle-api-v2.md) ----------

' The shuffle scope this page browses: a movie/TV library, or a library collection.
function shuffleScope() as dynamic
    if m.drill <> invalid then
        if m.drill.kind = "collection" then return { kind: "library_collection", id: Str_orEmpty(m.drill.collectionId) }
        return invalid
    end if
    if m.mode = "collection" then return { kind: CollRows_catalogSource(prm("collectionKind")), id: Str_orEmpty(prm("collectionId")) }
    if m.mode = "browse" and Shuffle_libraryMode(prm("mode")) then return { kind: "library", id: Str_orEmpty(prm("libraryId")) }
    return invalid
end function

' Movie, TV and mixed libraries (and collections) shuffle when the server offers it. A Movies- or
' Series-scoped view of a mixed library does not: a shuffle request carries no media type, so it
' would draw from both (Android TV, upstream #441).
function shuffleOffered() as boolean
    if not Str_isEmpty(prm("mediaType")) then return false
    sc = shuffleScope()
    if sc = invalid or sc.id = "" then return false
    return Shuffle_supports(sc.kind)
end function

' The server picks every item: POST /api/v2/shuffles, then play its first pick from the start.
sub shuffle()
    sc = shuffleScope()
    if sc = invalid then return
    if m.shuffleStarting = true then return
    m.shuffleStarting = true
    Shuffle_start(sc.kind, sc.id, "onShuffleStarted")
end sub

sub onShuffleStarted(event as object)
    resp = Api_result(event)
    m.shuffleStarting = false
    Shuffle_play(resp)
end sub

' ---------- Options menu ----------

sub openOptions()
    openOptionsFor(m.grid.itemFocused)
end sub

sub openOptionsFor(idx as integer)
    if idx < 0 or idx >= m.cards.Count() then return
    card = m.cards[idx]
    if card = invalid then return
    t = LCase(Str_orEmpty(card.type))
    if t = "collection" or t = "audiobook_group" or BoxSet_of(card) <> invalid then return
    m.optionsTarget = { index: idx, card: card }
    m.menu.title = Str_orEmpty(card.title)
    m.menu.actions = CardActions_build(card, "")
    m.menu.visible = true
    m.menu.setFocus(true)
end sub

sub onMenuChosen()
    target = m.optionsTarget
    m.grid.setFocus(true)
    if target = invalid then return
    patch = CardActions_perform(m.menu.chosen, target.card, "", target)
    if patch = invalid then return
    applyCardPatch(target.index, patch)
    ' Taken off the list this page shows: read the list again once the write has had a moment
    ' to land (the write is not answered), back to the card that had focus.
    ' (A patch carries only the keys it changes; comparing a missing one with false throws on a Roku.)
    gone = false
    if m.mode = "favorites" and patch.favorite <> invalid then gone = not patch.favorite
    if m.mode = "watchlist" and patch.inWatchlist <> invalid then gone = not patch.inWatchlist
    if gone and m.drill = invalid then
        if m.listEditTimer = invalid then
            m.listEditTimer = m.top.createChild("Timer")
            m.listEditTimer.repeat = false
            m.listEditTimer.duration = 1
            m.listEditTimer.observeField("fire", "onListEdited")
        end if
        m.listEditTimer.control = "stop"
        m.listEditTimer.control = "start"
    end if
end sub

sub onListEdited()
    if m.loading or not m.top.visible then return
    refreshInPlace("removed")
end sub

' Watchlist, Favorites and History: lists of the user's own data that change on other screens.
function isPersonalList() as boolean
    return m.drill = invalid and (m.mode = "favorites" or m.mode = "watchlist" or m.mode = "history")
end function

' A refused Mark as Watched / Unwatched (HomeCardActions.brs): put the card back, unless the grid
' has reloaded and another card sits at that index.
sub CardActions_rollback(target as dynamic, patch as object)
    if target = invalid then return
    applyCardPatch(target.index, patch)
end sub

sub applyCardPatch(index as dynamic, patch as object)
    if index = invalid or m.grid.content = invalid then return
    node = m.grid.content.getChild(index)
    if node = invalid then return
    if Str_isEmpty(node.contentId) then return ' an emptied cell (trimGrid)
    if patch.contentId <> invalid and Str_orEmpty(node.raw.content_id) <> patch.contentId then return
    raw = AA_copy(node.raw)
    us = AA_copy(raw.user_state)
    if patch.watched <> invalid then
        node.watched = patch.watched
        us.played = patch.watched
    end if
    if patch.favorite <> invalid then us.is_favorite = patch.favorite
    if patch.inWatchlist <> invalid then us.in_watchlist = patch.inWatchlist
    if patch.progress <> invalid then node.progress = patch.progress
    raw.user_state = us
    node.raw = raw
    if index < m.cards.Count() then m.cards[index] = raw
end sub

sub onMenuDismissed()
    m.grid.setFocus(true)
end sub

' ---------- Keys ----------

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then
        if m.grid.hasFocus() then LongPress_sawRelease()
        if key = "OK" then flushPendingSelect()
        return false
    end if
    if m.pendingSelect <> invalid and key <> "OK" then flushPendingSelect()
    if panelsOpen() then
        if key = "back" then
            closePanels()
            return true
        end if
        return true
    end if
    if m.rail.hasFocus() or m.rail.isInFocusChain() then
        if key = "back" then
            onRailExit()
            return true
        end if
        return false
    end if
    if key = "back" then
        return leaveDrill()
    end if
    ' Controls row.
    pills = visiblePills()
    for i = 0 to pills.Count() - 1
        if pills[i].hasFocus() then
            if key = "left" then
                if i > 0 then pills[i - 1].setFocus(true)
                return true
            else if key = "right" then
                if i < pills.Count() - 1 then
                    pills[i + 1].setFocus(true)
                else if m.rail.visible then
                    m.rail.setFocus(true)
                end if
                return true
            else if key = "down" then
                if m.grid.visible and m.cards.Count() > 0 then
                    m.grid.setFocus(true)
                else if m.retryBtn.visible then
                    m.retryBtn.setFocus(true)
                end if
                return true
            end if
            return false
        end if
    end for
    ' Genre chips.
    ci = focusedChipIndex()
    if ci >= 0 then
        if key = "left" then
            if ci > 0 then focusChip(ci - 1)
            return true
        else if key = "right" then
            if ci < m.chipNodes.Count() - 1 then focusChip(ci + 1)
            return true
        else if key = "down" then
            if m.grid.visible and m.cards.Count() > 0 then
                m.grid.setFocus(true)
            else if m.retryBtn.visible then
                m.retryBtn.setFocus(true)
            end if
            return true
        end if
        return false
    end if
    if m.grid.hasFocus() then
        if key = "up" then
            if visiblePills().Count() > 0 then
                pills = visiblePills()
                pills[0].setFocus(true)
                return true
            else if m.chips.visible and m.chipNodes.Count() > 0 then
                focusChip(m.chipFocus)
                return true
            end if
            return false
        else if key = "right" then
            ' The grid did not take Right (last column / last card): move to the A–Z rail.
            if m.rail.visible then
                m.rail.setFocus(true)
                return true
            end if
            return false
        else if key = "options" then
            openOptions()
            return true
        end if
    end if
    if m.retryBtn.hasFocus() and key = "right" and m.errClearBtn.visible then
        m.errClearBtn.setFocus(true)
        return true
    end if
    if m.errClearBtn.hasFocus() then
        if key = "left" then
            m.retryBtn.setFocus(true)
            return true
        else if key = "up" and visiblePills().Count() > 0 then
            pills = visiblePills()
            pills[0].setFocus(true)
            return true
        end if
        return false
    end if
    if m.retryBtn.hasFocus() and key = "up" then
        if visiblePills().Count() > 0 then
            pills = visiblePills()
            pills[0].setFocus(true)
            return true
        else if m.chips.visible and m.chipNodes.Count() > 0 then
            focusChip(m.chipFocus)
            return true
        end if
    end if
    return false
end function
