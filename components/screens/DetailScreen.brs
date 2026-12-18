' Movie / series / season / episode detail page (docs/design-spec.md §4.3, docs/api-spec.md §4.4–4.8).
' SPDX-License-Identifier: AGPL-3.0-or-later

sub init()
    ' The card overlays this page's rows were drawn under (onCardOverlays).
    m.overlayRev = CardOverlay_revision()
    m.loadedRev = -1         ' DataRev_current() when the item was last read (DataRevision.brs)
    m.page = m.top.findNode("page")
    m.hero = m.top.findNode("hero")
    m.backdrop = m.top.findNode("backdrop")
    ' The card's backdrop stays under the full-size one until it has loaded (onBackdropStatus).
    m.backdropHold = m.top.findNode("backdropHold")
    m.backdrop.observeField("loadStatus", "onBackdropStatus")
    m.logo = m.top.findNode("logo")
    m.logo.observeField("loadStatus", "onDetailLogoStatus")
    m.titleLabel = m.top.findNode("titleLabel")
    m.episodeLine = m.top.findNode("episodeLine")
    m.metaRow = m.top.findNode("metaRow")
    m.metaLabel = m.top.findNode("metaLabel")
    m.ratingChip = m.top.findNode("ratingChip")
    m.ratingRing = m.top.findNode("ratingRing")
    m.ratingLabel = m.top.findNode("ratingLabel")
    m.tagline = m.top.findNode("tagline")
    m.overview = m.top.findNode("overview")
    m.facts = m.top.findNode("facts")
    m.aiMarker = m.top.findNode("aiMarker")
    m.partsRow = m.top.findNode("partsRow")
    m.partChips = []
    m.parts = []
    m.partIndex = 0
    m.partsFocused = false
    m.partOfId = ""
    m.rangeLine = ""
    m.rangeLineFor = ""
    m.actions = m.top.findNode("actions")
    m.playBtn = m.top.findNode("playBtn")
    m.startOverBtn = m.top.findNode("startOverBtn")
    m.trailerBtn = m.top.findNode("trailerBtn")
    m.editionBtn = m.top.findNode("editionBtn")
    m.versionBtn = m.top.findNode("versionBtn")
    m.audioBtn = m.top.findNode("audioBtn")
    m.subtitlesBtn = m.top.findNode("subtitlesBtn")
    m.watchlistBtn = m.top.findNode("watchlistBtn")
    m.favBtn = m.top.findNode("favBtn")
    m.moreBtn = m.top.findNode("moreBtn")
    ' DetailCircleButton's `label` field is not one I18n_translateTree reads (keep in step with the XML).
    m.startOverBtn.label = Tx("Start Over")
    m.trailerBtn.label = Tx("Trailer")
    m.editionBtn.label = Tx("Edition")
    m.versionBtn.label = Tx("Version")
    m.audioBtn.label = Tx("Audio")
    m.subtitlesBtn.label = Tx("Subtitles")
    m.watchlistBtn.label = Tx("Watchlist")
    m.favBtn.label = Tx("Favorite")
    m.moreBtn.label = Tx("More")
    m.body = m.top.findNode("body")
    m.episodesSection = m.top.findNode("episodesSection")
    m.chipsGroup = m.top.findNode("chips")
    m.episodesMsg = m.top.findNode("episodesMsg")
    m.episodeRow = m.top.findNode("episodeRow")
    m.episodesRetryBtn = m.top.findNode("episodesRetryBtn")
    m.castSection = m.top.findNode("castSection")
    m.castRow = m.top.findNode("castRow")
    m.trailersSection = m.top.findNode("trailersSection")
    m.trailersRow = m.top.findNode("trailersRow")
    m.ytDialog = m.top.findNode("ytDialog")
    m.relatedSection = m.top.findNode("relatedSection")
    m.relatedHeader = m.top.findNode("relatedHeader")
    m.relatedRow = m.top.findNode("relatedRow")
    m.boxSetSection = m.top.findNode("boxSetSection")
    m.boxSetHeader = m.top.findNode("boxSetHeader")
    m.boxSetRow = m.top.findNode("boxSetRow")
    m.movieBoxSet = invalid
    m.boxSetShown = []
    m.boxSetMarked = -1
    m.boxSetEntered = false
    m.boxSetLibsAsked = false
    ' The collections the title is in (Silo Android #1007, ItemCollections.brs).
    m.collectionsSection = m.top.findNode("collectionsSection")
    m.collectionsHeader = m.top.findNode("collectionsHeader")
    m.collectionsRow = m.top.findNode("collectionsRow")
    m.collRow = invalid         ' the row drawn ({ kind, collection, items } / { kind, cards }), invalid = none
    m.collRaw = invalid         ' the last read's row before this Roku's filter, while it waits for the libraries
    m.collShown = []            ' the drawn row's entries in order: { what: "title"|"collection"|"explore", card }
    m.collSeq = 0               ' reads sent; an answer carries its number
    m.collLibs = invalid        ' { known, libs } read by this page when the shell published none (a deep link)
    m.collLibsAsked = false
    m.collSig = ""              ' FormatJson of the row drawn ("null" = none), so a same answer redraws nothing
    m.collCapsWord = ""         ' the capability last logged ("yes" / "no")
    m.detailsSection = m.top.findNode("detailsSection")
    m.detailsBox = m.top.findNode("detailsBox")
    m.detailsBg = m.top.findNode("detailsBg")
    m.factRows = m.top.findNode("factRows")
    m.spinner = m.top.findNode("spinner")
    m.errorGroup = m.top.findNode("errorGroup")
    m.errorLabel = m.top.findNode("errorLabel")
    m.retryBtn = m.top.findNode("retryBtn")
    m.menu = m.top.findNode("menu")
    m.scrollAnim = m.top.findNode("scrollAnim")
    m.scrollInterp = m.top.findNode("scrollInterp")

    m.item = invalid
    ' The library this page was opened in (LibraryScope.brs): its item, seasons and episodes reads
    ' send it, and the Edition / Version menus offer only that library's files.
    m.scope = { libraryId: "", origin: "" }   ' read from the params at the first load
    m.scopeLogged = false
    m.wideDetail = invalid    ' the title read without library_id, when the scoped read lists no file to start
    m.wideAsked = ""          ' the content id that read was sent for
    m.seed = invalid          ' the card this page was opened from, drawn until the detail lands (Nav_detailSeed)
    m.seedUsed = false        ' a seed is drawn once: a Retry after a failed read shows the spinner
    m.itemType = ""
    m.loading = false
    m.seasons = []
    m.episodes = []
    m.selectedSeason = invalid
    m.episodesSeq = 0         ' episodes reads sent (loadEpisodes); an answer carries its number
    m.nextUp = invalid
    m.recomputeNextUp = false
    m.seriesReturn = invalid    ' the episode a closed player asked this series page to land on (SeriesReturn.brs)
    m.currentEpisodeId = ""
    m.episodesFailed = false
    m.seasonsFailed = false
    m.episodesShownSeason = invalid
    m.zones = []
    m.zoneIndex = 0
    m.actionButtons = []
    m.actionIndex = 0
    m.heroFocus = invalid   ' HeroFocus.brs: the hero control last focused, by node id, for one title
    m.chips = []
    m.chipIndex = 0
    m.heroBottom = 690
    m.menuKind = "more"
    ' Playback selections for the title the selectors describe (the item, or a series' next-up episode).
    m.selFileId = ""            ' "" = Auto
    m.selEdition = invalid      ' the Edition picked (an Edition_list id, "" = unnamed); invalid = the last-played one
    m.shownFile = ""            ' the file the selectors showed last (target|file_id): tracks belong to a file
    m.resumeOtherCutLogged = "" ' the title whose saved position was in another edition (logged once)
    m.editionLogKey = ""        ' the edition choice last logged
    m.selAudio = invalid        ' ordinal into audio_tracks; invalid = Auto
    m.selSubtitle = invalid     ' combined subtitle index; invalid = Auto; -1 = Off
    m.playDetail = invalid      ' the next-up episode's item detail (series/season pages)
    ' Player picks (SeriesChoice_playerSaveMark): the counters for this page's series or movie when it
    ' was covered; a kind the player saved since goes back to Auto when the page shows again.
    m.trackSaveMark = invalid
    ' The series audio the server holds for selectorSeriesKey() (GET /audio-prefs): "unknown" until
    ' read, "none", or the stored body; it decides whether Auto's readout follows the server's
    ' unconverted swap (StartAudio.brs). The device's audio facts are probed once per show.
    m.audioPrefKey = ""
    m.audioPrefSaved = "unknown"
    m.audioPrefSeq = 0
    m.startAudioDevice = invalid
    m.autoAudioLogKey = ""
    m.trailers = []             ' Trailer_entries(m.item)
    m.ytTask = invalid
    m.onTop = false
    ThemeMusic_init(m.top.findNode("themeAudio"))

    m.playBtn.observeField("buttonSelected", "onPlay")
    m.startOverBtn.observeField("buttonSelected", "onStartOver")
    m.trailerBtn.observeField("buttonSelected", "onTrailerButton")
    m.watchlistBtn.observeField("buttonSelected", "onWatchlistToggle")
    m.favBtn.observeField("buttonSelected", "onFavoriteToggle")
    m.moreBtn.observeField("buttonSelected", "onMore")
    m.editionBtn.observeField("buttonSelected", "onEditionButton")
    m.versionBtn.observeField("buttonSelected", "onVersionButton")
    m.audioBtn.observeField("buttonSelected", "onAudioButton")
    m.subtitlesBtn.observeField("buttonSelected", "onSubtitlesButton")
    for each b in [m.startOverBtn, m.trailerBtn, m.editionBtn, m.versionBtn, m.audioBtn, m.subtitlesBtn, m.watchlistBtn, m.favBtn, m.moreBtn]
        b.observeField("width", "layoutActions")
    end for
    m.playBtn.observeField("width", "layoutActions")
    m.episodeRow.observeField("rowItemSelected", "onEpisodeSelected")
    m.episodeRailScale = -1.0
    m.ownsPosterScale = false
    layoutEpisodeRail()
    m.castRow.observeField("rowItemSelected", "onCastSelected")
    m.relatedRow.observeField("rowItemSelected", "onRelatedSelected")
    m.boxSetRow.observeField("rowItemSelected", "onBoxSetRowSelected")
    m.collectionsRow.observeField("rowItemSelected", "onCollectionsRowSelected")
    m.trailersRow.observeField("rowItemSelected", "onTrailerSelected")
    m.ytDialog.observeField("dismissed", "onYouTubeDialogDismissed")
    m.detailsBox.observeField("focusedChild", "onDetailsFocus")
    m.retryBtn.observeField("buttonSelected", "load")
    m.episodesRetryBtn.observeField("buttonSelected", "retryEpisodes")
    m.menu.observeField("chosen", "onMenuChosen")
    m.menu.observeField("dismissed", "onMenuDismissed")

    ' Auto translation of the shown season's episode descriptions (EpisodeTranslation.brs).
    m.trOnView = ""             ' "" = not read yet, else EpTr_onView
    m.trCapAsked = false
    m.trJob = invalid           ' { seasonId, seasonNumber, lang, polls } while a season's job runs
    m.trFired = {}              ' "<season id>|<lang>" already started on this page
    m.trDeferred = false        ' a season asked while another season's job ran
    m.trPaused = false
    m.trTimer = CreateObject("roSGNode", "Timer")
    m.trTimer.repeat = false
    m.trTimer.observeField("fire", "onTrTick")
end sub

' ---------- Lifecycle ----------

sub onScreenShown()
    m.onTop = true
    ' Card overlays (CardOverlayKeys.brs): a document that changed while this page was covered (or
    ' before its rows were built) draws its episode stills and posters again.
    if CardOverlay_watch("onCardOverlays", m.overlayRev) then
        onCardOverlays()
    else if layoutEpisodeRail() then
        relayoutBody()
    end if
    ' Back on top (Back from a page this one opened): its More Like This rail picks again.
    m.chainLeaving = false
    ' A closed player's stop that lands after this page read (PlaybackJobs.brs) reads it again.
    if m.global.hasField("playbackStopsLanded") then m.global.observeFieldScoped("playbackStopsLanded", "onStopLanded")
    ' A season job paused while the page was covered polls again.
    if m.trPaused then
        m.trPaused = false
        if m.trJob <> invalid then trSchedule()
    end if
    if m.item = invalid then
        if not m.loading then load()
        return
    end if
    refreshed = false
    if DataRev_current() <> m.loadedRev then
        refreshUserState()
        refreshed = true
    end if
    takePlayerTrackSaves(refreshed)
    if m.ytDialog.visible then
        m.ytDialog.setFocus(true)
    else
        focusZone(m.zoneIndex)
    end if
    ThemeMusic_show(m.item)
end sub

' The player this page opened closed (MainScene hands its result over before the page is shown):
' a series page lands on the episode it names once the refresh reads the season (Silo Android #802).
sub onChildResult(result as object)
    if result = invalid or Str_orEmpty(result.kind) <> "series_return" then return
    seriesId = ""
    if m.item <> invalid then seriesId = Str_orEmpty(m.item.content_id)
    t = SeriesReturn_accept(result, m.itemType, seriesId, SeriesReturn_identity(m.global.session))
    if t = invalid then
        Diag_log("[siku-detail] series return ignored (another page, series or identity)")
        return
    end if
    m.seriesReturn = t
    Diag_log("[siku-detail] series return episode=" + SeriesReturn_tag(t) + " reason=" + Str_orEmpty(t.reason))
end sub

' Covered (the player, another page) or closed: theme music never plays under anything else.
sub onScreenHidden()
    m.onTop = false
    m.trackSaveMark = SeriesChoice_playerSaveMark(pageTrackKey())
    if m.global.hasField("playbackStopsLanded") then m.global.unobserveFieldScoped("playbackStopsLanded")
    if m.trJob <> invalid then
        m.trTimer.control = "stop"
        m.trPaused = true
    end if
    CardOverlay_unwatch()
    ThemeMusic_stop()
end sub

' The card overlays that apply changed: the episode stills and the poster rails draw again.
sub onCardOverlays()
    m.overlayRev = CardOverlay_revision()
    ' Poster Size may be what changed (CardOverlays_notePosterScale bumps the revision): the rail
    ' takes its new size first, so the stills draw their badges at it.
    if layoutEpisodeRail() then relayoutBody()
    CardOverlay_refresh(m.episodeRow.content)
    CardOverlay_refresh(m.relatedRow.content)
    CardOverlay_refresh(m.boxSetRow.content)
    CardOverlay_refresh(m.collectionsRow.content)
end sub

' Opened without the shell (a deep link): the profile's settings were never read, and theme music
' and spoiler protection depend on them. Read them once; the answer lands in onSettingsLoaded.
sub ensureSettings()
    if Settings_available() or m.settingsRequested = true then return
    m.settingsRequested = true
    Settings_load()
end sub

function itemPath() as string
    return "/api/v2/catalog/items/" + Str_urlEncode(Str_orEmpty(m.top.params.itemId))
end function

sub load()
    m.loading = true
    m.errorGroup.visible = false
    m.spinner.visible = true
    if not m.seedUsed then
        m.seedUsed = true
        showSeed(m.top.params.seed)
    end if
    ensureSettings()
    m.spoilerSig = spoilerSignature()
    m.loadedRev = DataRev_current()
    if not m.scopeLogged then
        m.scopeLogged = true
        m.scope = LibScope_detail(m.top.params)
        Diag_log(LibScope_logLine(m.scope, m.top.params.itemType))
    end if
    Api_get(itemPath(), itemQuery(), "onItem")
end sub

' The page's item read: in the page's library when it was opened in one (LibraryScope.brs).
function itemQuery() as object
    return LibScope_query(Artwork_query({ image_size: "large" }, "detail"), m.scope.libraryId)
end function

' The page's own params for another page of the same title (its episode, season or series), which
' opens in the same library.
function sameTitleParams(p as object) as object
    if m.scope.libraryId <> "" then
        p.libraryId = m.scope.libraryId
        p.scopeFrom = m.scope.origin
    end if
    return p
end function

' A scoped read that lists no file Play could start (an episode with no file in this library, a
' read made while a file changed) shows every file: the title is read once more without library_id
' (LibScope_withWideVersions), as Silo's apps then offer every file.
sub loadWideDetail()
    if m.scope.libraryId = "" or m.item = invalid then return
    if m.itemType = "series" or m.itemType = "season" then return
    cid = Str_orEmpty(m.item.content_id)
    if cid = "" or LibScope_hasChoosable(m.item) then return
    if m.wideAsked = cid then return
    m.wideAsked = cid
    Diag_log("[siku-detail] scope library=" + m.scope.libraryId + " lists no file to start; reading every file")
    Api_get(itemPath(), { image_size: "small" }, "onWideDetail", { target: cid })
end sub

sub onWideDetail(event as object)
    resp = Api_result(event)
    if not resp.ok or resp.data = invalid or Type(resp.data) <> "roAssociativeArray" then
        m.wideAsked = ""
        return
    end if
    if resp.context = invalid or m.item = invalid or resp.context.target <> Str_orEmpty(m.item.content_id) then return
    m.wideDetail = resp.data
    updateSelectors()
end sub

function spoilerSignature() as string
    prefs = Spoilers_prefs()
    return Str_orEmpty(prefs.hideImages) + "|" + Str_orEmpty(prefs.hideOverviews)
end function

' The settings snapshot landed: start theme music if it is now on, and redraw what spoiler
' protection changes (hero, episode rail).
sub onSettingsLoaded()
    if m.onTop = true and m.item <> invalid then ThemeMusic_show(m.item)
    if layoutEpisodeRail() then relayoutBody()
    ' Version Auto follows the quality preference, which may only now be known.
    if m.item <> invalid then updateSelectors()
    sig = spoilerSignature()
    if sig = m.spoilerSig then return
    m.spoilerSig = sig
    if m.item = invalid then return
    renderHero()
    if m.selectedSeason <> invalid then loadEpisodes(m.selectedSeason)
end sub

' Opened from a movie or series card (Silo Android #971): the hero draws the card's title, facts,
' overview and artwork at once, with Play reading "Loading…" and the other actions hidden. m.item
' stays invalid, so every other path still waits for the detail; keys other than Back do nothing.
sub showSeed(seed as dynamic)
    if seed = invalid or Type(seed) <> "roAssociativeArray" then return
    if Str_orEmpty(seed.content_id) <> Str_orEmpty(m.top.params.itemId) then return
    m.seed = seed
    m.itemType = LCase(Str_orEmpty(seed["type"]))
    m.spinner.visible = false
    m.hero.visible = true
    renderHero()
    Diag_log(Diag_join(["[siku-detail] drawn from the card type=", m.itemType, " backdrop=", Session_boolWord(m.backdrop.uri <> ""), " logo=", Session_boolWord(m.logo.visible)]))
end sub

' The seed's actions: Play only, reading "Loading…" and ignoring OK until the detail lands.
sub showSeedActions()
    for each b in [m.startOverBtn, m.trailerBtn, m.editionBtn, m.versionBtn, m.audioBtn, m.subtitlesBtn, m.watchlistBtn, m.favBtn, m.moreBtn]
        b.visible = false
    end for
    m.playBtn.text = Tx("Loading…")
    m.playBtn.disabled = true
    if m.itemType = "series" then m.playBtn.fixedWidth = 340
    m.playBtn.setFocus(true)
end sub

' The full-size backdrop loaded: the card's copy under it goes.
sub onBackdropStatus()
    if m.backdrop.loadStatus = "ready" and m.backdropHold.uri <> "" then m.backdropHold.uri = ""
end sub

sub showError(msg as string)
    m.spinner.visible = false
    ' A card seed is never kept in place of the error.
    if m.seed <> invalid then
        m.seed = invalid
        m.hero.visible = false
        m.backdropHold.uri = ""
        Diag_log("[siku-detail] detail read failed; the card's copy is cleared")
    end if
    m.errorGroup.visible = true
    m.errorLabel.text = msg
    m.retryBtn.setFocus(true)
    Launch_ready("detail")
end sub

sub onItem(event as object)
    resp = Api_result(event)
    m.loading = false
    if not resp.ok or resp.data = invalid or Type(resp.data) <> "roAssociativeArray" then
        showError(Api_errorText(resp))
        return
    end if
    m.spinner.visible = false
    m.hero.visible = true
    ' Series audio/subtitle picks that have not landed: resend them, and show them meanwhile.
    SeriesChoice_flush()
    m.item = SeriesChoice_overlay(resp.data)
    m.itemType = LCase(Str_orEmpty(m.item.type))
    renderHero()
    m.seed = invalid ' the detail replaced the card (renderHero kept its backdrop until the new one loads)
    renderCast()
    renderTrailers()
    renderDetails()
    layoutBody()
    buildZones()
    m.zoneIndex = 0
    focusZone(0, true)
    Launch_ready("detail")
    ensureSettings()
    ThemeMusic_show(m.item)
    loadWideDetail()

    seriesId = Str_orEmpty(m.item.series_id)
    if m.itemType = "series" then seriesId = Str_orEmpty(m.item.content_id)
    if m.itemType = "series" or m.itemType = "season" or m.itemType = "episode" then
        if seriesId <> "" then
            m.episodesSection.visible = true
            m.episodesMsg.visible = true
            m.episodesMsg.text = Tx("Loading episodes…")
            layoutBody()
            buildZones()
            loadSeasons()
        end if
    end if
    if m.itemType = "movie" or m.itemType = "series" then
        Api_get("/api/v2/recommendations/similar/" + Str_urlEncode(Str_orEmpty(m.item.content_id)), Artwork_query({ limit: 12, image_size: "medium" }, "similar", Theme_posterScale()), "onSimilar")
    end if
    loadMovieBoxSet()
    loadItemCollections()
    ' Shuffle entry points in the More menu depend on the server's capability.
    Shuffle_refreshCaps("onShuffleCaps")
end sub

sub onShuffleCaps(event as object)
    Shuffle_storeCaps(event)
end sub

' After playback or a state change elsewhere: refetch user state silently.
' A player's stop reached the server while this page was on top: the read made when the player
' closed (its stopTimeout ran out, or a retry delivered the stop) may predate the final position,
' so the item, its episodes and next-up are read again (Silo Android #954 / #955: the server's
' resume point and watched marks once the stop lands).
sub onStopLanded()
    if m.onTop <> true or m.item = invalid or m.loading then return
    if DataRev_current() = m.loadedRev then return
    Diag_log("[siku-detail] playback stop landed after the page read; reading again")
    refreshUserState()
end sub

sub refreshUserState()
    m.loadedRev = DataRev_current()
    Api_get(itemPath(), itemQuery(), "onItemRefreshed")
    ' The box set row's watched marks follow too; a failed read keeps what it shows.
    loadMovieBoxSet()
    ' A collection edited elsewhere shows on return (TvItemDetailViewModel.refreshOnReturn).
    loadItemCollections()
end sub

sub onItemRefreshed(event as object)
    resp = Api_result(event)
    if resp.ok and resp.data <> invalid and Type(resp.data) = "roAssociativeArray" then
        m.item = SeriesChoice_overlay(resp.data)
        updatePrimary()
        updateToggles()
        loadWideDetail()
    else if m.seriesReturn = invalid then
        return
    end if
    ' Watched flags and the server's next-up may have moved (TvItemDetailViewModel.refreshOnReturn
    ' reloads the season and re-resolves next-up): pick it again when the episodes land. A series
    ' return in another season loads that season first (Silo Android #802).
    if m.selectedSeason <> invalid then
        season = SeriesReturn_seasonToLoad(m.seriesReturn, m.selectedSeason, m.seasons)
        if season >= 0 then
            Diag_log("[siku-detail] series return loads season " + season.ToStr())
            selectSeason(season)
        else
            loadEpisodes(m.selectedSeason)
        end if
        m.recomputeNextUp = true
    end if
end sub

' ---------- Hero ----------

function seriesIdOf() as string
    if m.itemType = "series" then return Str_orEmpty(m.item.content_id)
    return Str_orEmpty(m.item.series_id)
end function

function namesOf(list as dynamic) as object
    out = []
    for each e in Arr_or(list)
        if Type(e) = "roAssociativeArray" then
            n = Str_orEmpty(e.name)
            if n = "" then n = Str_orEmpty(e.title)
            if n <> "" then out.Push(n)
        else
            s = Str_orEmpty(e)
            if s <> "" then out.Push(s)
        end if
    end for
    return out
end function

function joinNames(names as object, maxCount as integer) as string
    out = ""
    n = 0
    for each s in names
        if n >= maxCount then exit for
        if out <> "" then out = out + ", "
        out = out + s
        n = n + 1
    end for
    return out
end function

function crewNames(job as string) as object
    out = []
    for each c in Arr_or(m.item.crew)
        if LCase(Str_orEmpty(c.job)) = LCase(job) and not Str_isEmpty(c.name) then out.Push(c.name)
    end for
    return out
end function

function toInt(v as dynamic) as integer
    if v = invalid then return 0
    t = Type(v)
    if t = "roInt" or t = "Integer" or t = "roFloat" or t = "Float" or t = "roDouble" or t = "Double" then return Int(v)
    return Int(Val(Str_orEmpty(v)))
end function

function yearOf(it as object) as string
    if it.year <> invalid then return Str_orEmpty(it.year)
    for each k in ["release_date", "first_air_date", "air_date"]
        d = Str_orEmpty(it[k])
        if Len(d) >= 4 then return Left(d, 4)
    end for
    return ""
end function

' The hero's facts line: year · length (of the file the page shows) · seasons · genres · rating.
function heroMetaText(it as object, t as string) as string
    tokens = []
    y = yearOf(it)
    if y <> "" then tokens.Push(y)
    lengthSec = detailLengthSeconds(it, t)
    if lengthSec > 0 then tokens.Push(Time_runtime(lengthSec))
    if t = "series" and it.season_count <> invalid then
        sc = toInt(it.season_count)
        tokens.Push(TxP("1 season", "{0} seasons", sc))
    end if
    genres = namesOf(it.genres)
    if genres.Count() > 0 then tokens.Push(joinNames(genres, 3))
    ratings = Arr_or(it.ratings)
    if ratings.Count() > 0 and not Str_isEmpty(ratings[0].display) then
        tokens.Push(Str_orEmpty(ratings[0].name) + " " + ratings[0].display)
    end if
    return Str_joinDots(tokens)
end function

sub renderHero()
    it = m.item
    ' No detail yet: the card it was opened from (showSeed).
    provisional = it = invalid
    if provisional then it = m.seed
    if it = invalid then return
    t = m.itemType
    ' An episode prefers the series backdrop newer servers send (#711; never a still, so spoiler
    ' protection keeps it). Otherwise an unwatched episode's still (or a backdrop the server does
    ' not mark as series art) is not shown (Spoilers.brs).
    backdropUri = Url_resolve(Spoilers_heroBackdropUrl(it))
    if backdropUri = "" and t = "episode" then backdropUri = Url_resolve(Spoilers_imageUrl(it, "still"))
    ' The detail's larger backdrop replaces the card's: keep the card's drawn until it loads.
    if m.seed <> invalid and not provisional and backdropUri <> "" and backdropUri <> m.backdrop.uri and m.backdrop.loadStatus = "ready" then
        m.backdropHold.uri = m.backdrop.uri
    end if
    if backdropUri = "" then m.backdropHold.uri = ""
    m.backdrop.uri = backdropUri

    heading = Str_orEmpty(it.title)
    epLine = ""
    if t = "episode" then
        if not Str_isEmpty(it.series_title) then heading = it.series_title
        ' "S2 · E8 · Title", or a sports game's air date in place of the code (Silo Android #1035).
        epLine = Str_joinDots([EpLabel_of(it, "short"), it.title])
    else if t = "season" then
        ' "Season N" in the interface language, not the provider's title (Silo Android #1242); a season
        ' opened without its series is headed by that label alone, without the series logo.
        if not Str_isEmpty(it.series_title) then
            heading = it.series_title
            epLine = Seasons_label(it)
        else
            heading = Seasons_label(it)
        end if
    else if t = "series" and m.nextUp <> invalid then
        epLine = Str_joinDots([EpLabel_of(m.nextUp, "short", seriesEpisodeLabels()), m.nextUp.title])
    end if

    logoUrl = Url_resolve(it.logo_url)
    if not Settings_showTitleArt() then logoUrl = "" ' Settings → General → Show title art
    if t = "season" and Str_isEmpty(it.series_title) then logoUrl = ""
    m.titleLabel.visible = logoUrl = ""
    m.titleLabel.text = heading
    m.logo.visible = logoUrl <> ""
    m.logo.uri = logoUrl
    ' A logo that already failed (the same address again, or a failure reported at once) gives way now.
    if logoUrl <> "" and m.logo.loadStatus = "failed" then onDetailLogoStatus()
    m.episodeLine.text = epLine
    m.episodeLine.visible = epLine <> ""

    m.metaLabel.text = heroMetaText(it, t)
    rating = Str_orEmpty(it.content_rating)
    m.ratingChip.visible = rating <> ""
    m.ratingLabel.text = rating
    m.metaRow.visible = m.metaLabel.text <> "" or rating <> ""

    m.tagline.text = Str_orEmpty(it.tagline)
    m.tagline.visible = m.tagline.text <> ""
    m.overview.text = heroOverviewText(it)
    m.overview.visible = m.overview.text <> ""
    m.aiMarker.visible = m.overview.visible and overviewMachineTranslated(it)
    if t = "episode" then applyEpisodePart()

    factParts = []
    cast = Arr_or(it.cast)
    if cast.Count() > 0 then factParts.Push(TxF("Starring {0}", [joinNames(namesOf(cast), 3)]))
    if not provisional then
        directors = crewNames("Director")
        if directors.Count() > 0 then factParts.Push(TxF("Directed by {0}", [joinNames(directors, 2)]))
    end if
    m.facts.text = Str_joinDots(factParts)
    m.facts.visible = m.facts.text <> ""

    m.actions.visible = true
    if provisional then
        showSeedActions()
    else
        ' A seed hid these and disabled Play (showSeedActions); the rest follow the detail.
        m.watchlistBtn.visible = true
        m.favBtn.visible = true
        m.moreBtn.visible = true
        updateToggles()
        updatePrimary()
    end if
    layoutHero()
end sub

' The hero's description; spoiler protection may hide it (Spoilers.brs).
function heroOverviewText(it as object) as string
    return Spoilers_overview(it)
end function

' "Translated by AI" marks only a machine-translated overview (upstream hasMachineTranslatedOverview).
function overviewMachineTranslated(it as dynamic) as boolean
    if it = invalid or Type(it) <> "roAssociativeArray" then return false
    for each f in Arr_or(it.machine_translated_fields)
        if LCase(Str_orEmpty(f)) = "overview" then return true
    end for
    return false
end function

sub layoutHero()
    x = 100
    y = 116
    gap = 18
    if m.logo.visible then
        m.logo.translation = [x, y]
        y = y + 160 + gap
    else
        m.titleLabel.translation = [x, y]
        y = y + Label_height(m.titleLabel) + gap
    end if
    if m.episodeLine.visible then
        m.episodeLine.translation = [x, y]
        y = y + 40 + gap
    end if
    if m.metaRow.visible then
        m.metaRow.translation = [x, y]
        m.metaLabel.width = 0
        mw = Label_width(m.metaLabel)
        m.metaLabel.height = 34
        m.metaLabel.vertAlign = "center"
        if m.ratingChip.visible then
            m.ratingLabel.width = 0
            rw = Label_width(m.ratingLabel) + 20
            m.ratingLabel.width = rw
            m.ratingRing.width = rw
            cx = 0
            if mw > 0 then cx = mw + 16
            m.ratingChip.translation = [cx, 0]
        end if
        y = y + 34 + gap
    end if
    if m.tagline.visible then
        m.tagline.translation = [x, y]
        y = y + 34 + gap
    end if
    if m.overview.visible then
        m.overview.translation = [x, y]
        y = y + Label_height(m.overview) + gap
    end if
    if m.aiMarker.visible then
        m.aiMarker.translation = [x, y - 8]
        y = y + 30 + gap - 8
    end if
    if m.partsRow.visible then
        m.partsRow.translation = [x, y]
        y = y + 44 + gap
    end if
    if m.facts.visible then
        m.facts.translation = [x, y]
        y = y + 30 + gap
    end if
    actionsY = y + 14
    if actionsY < 560 then actionsY = 560
    m.actions.translation = [x, actionsY]
    layoutActions()
    m.heroBottom = actionsY + 76 + 64
    layoutBody()
end sub

sub layoutActions()
    x = 0
    gap = 18
    m.actionButtons = []
    for each b in [m.playBtn, m.startOverBtn, m.trailerBtn, m.editionBtn, m.versionBtn, m.audioBtn, m.subtitlesBtn, m.watchlistBtn, m.favBtn, m.moreBtn]
        if b.visible then
            b.translation = [x, 0]
            x = x + b.width + gap
            m.actionButtons.Push(b)
        end if
    end for
    syncActionFocus()
end sub

' The row was rebuilt (a control showed or hid): the index follows the focused control, and a
' focused control that hid hands focus to the resolved target (the memory itself stays).
sub syncActionFocus()
    if m.item = invalid or m.zones = invalid or m.zones.Count() = 0 then return
    if zoneName() <> "actions" then return
    for i = 0 to m.actionButtons.Count() - 1
        if m.actionButtons[i].hasFocus() then
            m.actionIndex = i
            return
        end if
    end for
    for each b in [m.playBtn, m.startOverBtn, m.trailerBtn, m.editionBtn, m.versionBtn, m.audioBtn, m.subtitlesBtn, m.watchlistBtn, m.favBtn, m.moreBtn]
        if b.hasFocus() then
            focusHeroAction(false)
            return
        end if
    end for
end sub

' Focuses the hero control the viewer last focused on this title, else Play (Silo Android #1099).
sub focusHeroAction(logIt as boolean)
    if m.actionButtons.Count() = 0 then return
    shown = []
    for each b in m.actionButtons
        shown.Push(b.id)
    end for
    remembered = HeroFocus_for(m.heroFocus, m.item.content_id)
    res = HeroFocus_resolve(remembered, shown)
    m.actionIndex = 0
    for i = 0 to m.actionButtons.Count() - 1
        if m.actionButtons[i].id = res.target then m.actionIndex = i
    end for
    m.actionButtons[m.actionIndex].setFocus(true)
    if logIt then Diag_log("[siku-detail] hero focus return " + HeroFocus_logText(remembered, res))
end sub

' Resume position of an item or episode from its user_data (seconds), 0 if none.
' (Silo Android #1263, DetailResume.kt: more than 30 s in and short of the end.)
function resumeOf(it as dynamic) as float
    if it = invalid or Type(it) <> "roAssociativeArray" then return 0
    return Edition_resumeSeconds(it.user_data)
end function

' The position Play resumes from on this page: the item's (a series' next-up episode's) saved one,
' and only while the shown file belongs to the edition it was saved in; another cut starts over.
function playResume() as float
    if m.itemType = "series" or m.itemType = "season" then
        it = m.nextUp
        versions = playVersions()
    else
        it = m.item
        versions = playVersions()
    end if
    r = resumeOf(it)
    if r <= 0 then return 0
    if it <> invalid and not Edition_savedPositionMatches(it.user_data, displayVersion(), versions) then
        if m.resumeOtherCutLogged <> Str_orEmpty(it.content_id) then
            m.resumeOtherCutLogged = Str_orEmpty(it.content_id)
            Diag_log("[siku-detail] saved position is in another edition; Play starts over")
        end if
        return 0
    end if
    return r
end function

sub updatePrimary()
    t = m.itemType
    resume = 0.0
    dated = ""
    label = Tx("Play")
    canPlay = true
    if t = "series" or t = "season" then
        ep = m.nextUp
        if ep <> invalid then
            resume = playResume()
            sn = Str_orEmpty(ep.season_number)
            en = Str_orEmpty(ep.episode_number)
            ' A sports series (episode_labels "air_date", Silo Android #1035) reads "Play Nov 20, 2026";
            ' resuming reads a plain "Resume" ("Resume {0}" names a time, not a date).
            dated = EpLabel_airDate(EpLabel_labelsOf(ep, seriesEpisodeLabels()), ep.air_date)
            last = EpRange_end(ep)
            if dated <> "" then
                label = TxF("Play {0}", [dated])
                if resume > 0 then label = Tx("Resume")
            else if last >= 0 then
                ' A multi-episode video names its whole range, on a season page too (Silo Android #1098).
                code = TxF("S{0}·E{1}–E{2}", [sn, en, last.ToStr()])
                label = TxF("Play {0}", [code])
                if resume > 0 then label = TxF("Resume {0}", [code])
                dated = code ' grows the pill like a date
            else if t = "series" then
                label = TxF("Play S{0}:E{1}", [sn, en])
                if resume > 0 then label = TxF("Resume S{0}:E{1}", [sn, en])
            else
                label = TxF("Play E{0}", [en])
                if resume > 0 then label = TxF("Resume E{0}", [en])
            end if
        else
            canPlay = not Str_isEmpty(m.item.play_content_id) or m.episodes.Count() > 0
        end if
        ' A dated label outgrows the series slot, so the pill grows from the same minimum.
        if dated = "" then
            m.playBtn.minWidth = 0
            m.playBtn.fixedWidth = 340
        else
            m.playBtn.fixedWidth = 0
            m.playBtn.minWidth = 340
        end if
    else
        resume = playResume()
        if resume > 0 then label = TxF("Resume {0}", [Time_clock(resume)])
        versions = Arr_or(m.item.versions)
        canPlay = versions.Count() > 0 or m.item.user_data <> invalid
    end if
    m.playBtn.text = label
    m.playBtn.disabled = not canPlay
    ' The watched share shades Play while it resumes (Silo Android #1263).
    fill = -1.0
    if resume > 0 then
        resumeItem = m.item
        if t = "series" or t = "season" then resumeItem = m.nextUp
        if resumeItem <> invalid and Type(resumeItem.user_data) = "roAssociativeArray" then fill = Edition_resumeFraction(resume, resumeItem.user_data.duration_seconds)
    end if
    m.playBtn.timerFill = fill
    m.startOverBtn.visible = resume > 0
    updateSelectors()
end sub

' ---------- Version / Audio / Subtitles selectors (design-spec §4.3) ----------

' The item whose playback the selectors describe: the title itself, or a series' next-up episode.
function selectorTargetId() as string
    if m.itemType = "series" or m.itemType = "season" then
        if m.nextUp = invalid then return ""
        return Str_orEmpty(m.nextUp.content_id)
    end if
    return Str_orEmpty(m.item.content_id)
end function

' The length the header shows (Silo's selectedMediaRuntimeMinutes): the shown file's measured
' duration, else the catalog runtime (minutes). Silo sends 0 for either when unknown; 0 = none.
function detailLengthSeconds(it as object, t as string) as integer
    if t <> "series" and t <> "season" and m.item <> invalid then
        v = displayVersion()
        if v <> invalid then
            d = Content_num(v.duration)
            if d > 0 then return Int(d + 0.5)
        end if
    end if
    r = toInt(it.runtime)
    if r > 0 then return r * 60
    return 0
end function

function playVersions() as object
    if m.itemType = "series" or m.itemType = "season" then
        if m.playDetail = invalid or Str_orEmpty(m.playDetail.content_id) <> selectorTargetId() then return []
        return Arr_or(m.playDetail.versions)
    end if
    return Arr_or(m.item.versions)
end function

' The item detail the selectors describe: the title itself, or a series' next-up episode once its
' detail landed; invalid meanwhile.
' On a page opened in a library (LibraryScope.brs) the menus offer only that library's files: a
' series' next-up episode's detail (read unscoped, like Silo's watch state) keeps the files the
' library's episode list listed for it, and a movie or episode page whose scoped read lists no file
' to start offers every file.
function selectorDetail() as dynamic
    if m.itemType = "series" or m.itemType = "season" then
        if m.playDetail = invalid or Str_orEmpty(m.playDetail.content_id) <> selectorTargetId() then return invalid
        if m.scope.libraryId = "" then return m.playDetail
        return LibScope_filterVersions(m.playDetail, LibScope_fileIds(m.nextUp))
    end if
    if m.scope.libraryId <> "" then return LibScope_withWideVersions(m.item, m.wideDetail)
    return m.item
end function

' The editions and the file the selectors show (Edition.brs, Silo Android #899): the Version pick,
' else Version Auto within the picked or last-played edition for the quality preference.
function selectorState() as object
    return Edition_resolve(selectorDetail(), m.selFileId, m.selEdition, Settings_quality())
end function

' The version the selectors show and Play starts.
function displayVersion() as dynamic
    return selectorState().version
end function

' The files the Version menu offers: the current edition's (first parts), else every version.
function editionFiles(st as object) as object
    if st.edition >= 0 and st.edition < st.editions.Count() then return st.editions[st.edition].files
    return playVersions()
end function

function editionName(e as object) as string
    if e.label = "" then return Tx("Standard")
    return e.label
end function

' Fetches the next-up episode's detail (its versions and tracks) for series/season pages.
sub loadPlayDetail()
    target = selectorTargetId()
    if target = "" then return
    if m.playDetail <> invalid and Str_orEmpty(m.playDetail.content_id) = target then return
    m.playDetail = invalid
    m.selFileId = ""
    ' A new next-up target opens on its own last-played edition.
    m.selEdition = invalid
    m.selAudio = invalid
    m.selSubtitle = invalid
    updateSelectors()
    Api_get("/api/v2/catalog/items/" + Str_urlEncode(target), { image_size: "small" }, "onPlayDetail", { target: target })
end sub

sub onPlayDetail(event as object)
    resp = Api_result(event)
    if not resp.ok or resp.data = invalid or Type(resp.data) <> "roAssociativeArray" then return
    if resp.context = invalid or resp.context.target <> selectorTargetId() then return
    m.playDetail = SeriesChoice_overlay(resp.data)
    updateSelectors()
end sub

function audioValueLabel(v as object) as string
    tracks = Arr_or(v.audio_tracks)
    if m.selAudio <> invalid and m.selAudio >= 0 and m.selAudio < tracks.Count() then return Tracks_audioSummary(tracks[m.selAudio], m.selAudio)
    ' Auto names what a start plays here: the effective track, or the same-language track the
    ' server plays unconverted in its place (StartAudio.brs).
    eff = Tracks_autoAudioOrdinal(v)
    o = eff
    if eff >= 0 and tracks.Count() > 1 then
        saved = audioSavedState(selectorSeriesKey())
        o = StartAudio_readoutOrdinal(v, startAudioDevice(), saved)
        logAutoAudio(v, eff, o, saved)
    end if
    if o < 0 then return Tx("Auto")
    return TxF("Auto · {0}", [Tracks_audioSummary(tracks[o], o)])
end function

function subtitleValueLabel(v as object) as string
    tracks = Arr_or(v.subtitle_tracks)
    if m.selSubtitle = invalid then return Tx("Auto")
    if m.selSubtitle = -1 then return Tx("Off")
    o = Tracks_subtitleOrdinal(tracks, m.selSubtitle)
    if o < 0 then return Tx("On")
    return Tracks_subtitleSummary(tracks[o], o)
end function

' One console line each time Auto's audio readout is decided anew for a file.
sub logAutoAudio(v as object, eff as integer, o as integer, saved as dynamic)
    tracks = Arr_or(v.audio_tracks)
    state = "saved"
    if Type(saved) = "roString" or Type(saved) = "String" then state = saved
    key = Str_orEmpty(v.file_id) + "|" + eff.ToStr() + "|" + o.ToStr() + "|" + state
    if key = m.autoAudioLogKey then return
    m.autoAudioLogKey = key
    line = "[siku-detail] auto audio effective=" + eff.ToStr() + " (" + StartAudio_family(tracks[eff].codec) + ")"
    if o <> eff then
        line = line + " names=" + o.ToStr() + " (" + StartAudio_family(tracks[o].codec) + "): the server plays it as is in place of a conversion"
    else
        line = line + " names it saved=" + state
    end if
    Diag_log(line)
end sub

' Each selector shows only when there is more than one real choice ("Auto" and "Off" don't count):
' Edition with two editions or more, Version with two files or more in the current edition.
sub updateSelectors()
    st = selectorState()
    v = st.version
    files = editionFiles(st)
    showEditions = st.editions.Count() > 1
    m.editionBtn.visible = showEditions and v <> invalid
    if m.editionBtn.visible then m.editionBtn.label = TxF("Edition · {0}", [editionName(st.editions[st.edition])])
    m.versionBtn.visible = files.Count() > 1
    if v <> invalid then
        ' Track picks belong to a file: when the shown file changes under them (a new quality
        ' preference, a refreshed history), they start over from Auto, as Android TV does.
        shown = selectorTargetId() + "|" + Str_orEmpty(v.file_id)
        if m.shownFile <> "" and shown <> m.shownFile and Left(m.shownFile, Len(selectorTargetId()) + 1) = selectorTargetId() + "|" then
            if m.selAudio <> invalid or m.selSubtitle <> invalid then Diag_log("[siku-detail] shown file changed; audio and subtitle picks back to Auto")
            m.selAudio = invalid
            m.selSubtitle = invalid
        end if
        if shown <> m.shownFile and m.itemType <> "series" and m.itemType <> "season" and m.shownFile <> "" then
            ' The header's length is the shown file's (another cut can run longer).
            meta = heroMetaText(m.item, m.itemType)
            if meta <> m.metaLabel.text then
                m.metaLabel.text = meta
                layoutHero()
            end if
        end if
        m.shownFile = shown
        logEdition(st)
        compact = Tracks_versionCompact(v) ' Tx("Auto") when nothing is known
        if m.selFileId = "" and compact <> Tx("Auto") then compact = TxF("Auto · {0}", [compact])
        m.versionBtn.label = TxF("Version · {0}", [compact])
        audio = Arr_or(v.audio_tracks)
        m.audioBtn.visible = audio.Count() > 1
        m.audioBtn.label = TxF("Audio · {0}", [audioValueLabel(v)])
        subs = Arr_or(v.subtitle_tracks)
        m.subtitlesBtn.visible = subs.Count() > 1
        m.subtitlesBtn.label = TxF("Subtitles · {0}", [subtitleValueLabel(v)])
    else
        m.audioBtn.visible = false
        m.subtitlesBtn.visible = false
    end if
    layoutActions()
end sub

' One console line each time the edition the page shows is decided anew (titles with editions only).
sub logEdition(st as object)
    if st.editions.Count() < 2 or st.edition < 0 then return
    key = selectorTargetId() + "|" + st.editions[st.edition].id + "|" + st.source + "|" + Settings_quality()
    if key = m.editionLogKey then return
    m.editionLogKey = key
    if st.source = "picked" then return ' onSelectorChosen logs the pick
    ' source=server_first: nothing played, so the first edition the server lists (Silo Android #1133).
    line = "[siku-detail] edition source=" + st.source + " editions=" + st.editions.Count().ToStr() + " versions=" + editionFiles(st).Count().ToStr()
    line = line + " quality=" + Settings_quality() + " shown=" + Tracks_versionCompact(st.version)
    if st.laterPart then line = line + " (resuming a later part)"
    Diag_log(line)
end sub

sub openSelectorMenu(kind as string, title as string, acts as object)
    m.menuKind = kind
    m.menu.title = title
    m.menu.actions = acts
    m.menu.visible = true
    m.menu.setFocus(true)
end sub

' Edition (Silo Android #899): one row per cut, each with the file Version Auto would play in it.
' There is no Auto row; picking a cut puts Version back on Auto within it.
sub onEditionButton()
    st = selectorState()
    q = Settings_quality()
    acts = []
    for i = 0 to st.editions.Count() - 1
        e = st.editions[i]
        acts.Push({ id: "e:" + e.id, label: editionName(e), detail: Tracks_versionShort(Edition_autoFile(e, q)), checked: i = st.edition })
    end for
    openSelectorMenu("edition", Tx("Edition"), acts)
end sub

' Version: Auto (the current edition's first listed file the quality preference allows) and that edition's files.
sub onVersionButton()
    acts = [{ id: "auto", label: Tx("Auto"), detail: Tx("Best match for this device"), checked: m.selFileId = "" }]
    for each v in editionFiles(selectorState())
        fid = Str_orEmpty(v.file_id)
        acts.Push({ id: "v:" + fid, label: Tracks_versionShort(v), detail: Tracks_versionDetail(v), checked: fid = m.selFileId })
    end for
    openSelectorMenu("version", Tx("Version"), acts)
end sub

sub onAudioButton()
    v = displayVersion()
    if v = invalid then return
    acts = [{ id: "auto", label: Tx("Auto"), detail: Tx("Use your Playback audio preference"), checked: m.selAudio = invalid }]
    tracks = Arr_or(v.audio_tracks)
    for i = 0 to tracks.Count() - 1
        t = tracks[i]
        acts.Push({ id: "a:" + i.ToStr(), label: Tracks_audioTitle(t, i), detail: Tracks_audioDetail(t), checked: m.selAudio = i })
    end for
    openSelectorMenu("audio", Tx("Audio"), acts)
end sub

sub onSubtitlesButton()
    v = displayVersion()
    if v = invalid then return
    acts = [
        { id: "auto", label: Tx("Auto"), detail: Tx("Use your subtitle preferences"), checked: m.selSubtitle = invalid }
        { id: "off", label: Tx("Off"), detail: Tx("Start without subtitles"), checked: m.selSubtitle = -1 }
    ]
    tracks = Arr_or(v.subtitle_tracks)
    comb = Tracks_subtitleCombined(tracks)
    for i = 0 to tracks.Count() - 1
        t = tracks[i]
        if Tracks_subtitleUnplayable(t) then
            ' A track the server has no way to show (Silo Android #776): listed, never chosen, so
            ' it never goes into the start request.
            acts.Push({ id: "na:" + comb[i].ToStr(), label: Tracks_subtitleTitle(t, i), detail: Tx("Unsupported format"), checked: false })
        else
            acts.Push({ id: "s:" + comb[i].ToStr(), label: Tracks_subtitleTitle(t, i), detail: Tracks_subtitleDetail(t), checked: m.selSubtitle = comb[i] })
        end if
    end for
    openSelectorMenu("subtitle", Tx("Subtitles"), acts)
end sub

sub onSelectorChosen(kind as string, id as string)
    if kind = "edition" then
        if Left(id, 2) <> "e:" then return
        m.selEdition = Mid(id, 3)
        ' Version goes back to Auto within the cut; tracks are per file and start from Auto too.
        m.selFileId = ""
        m.selAudio = invalid
        m.selSubtitle = invalid
        st = selectorState()
        Diag_log("[siku-detail] edition picked versions=" + editionFiles(st).Count().ToStr() + " shown=" + Tracks_versionCompact(st.version) + " (Version on Auto)")
    else if kind = "version" then
        if id = "auto" then
            m.selFileId = ""
        else if Left(id, 2) = "v:" then
            m.selFileId = Mid(id, 3)
            ' Tracks are per file; a new file starts from Auto again.
            m.selAudio = invalid
            m.selSubtitle = invalid
        end if
    else if kind = "audio" then
        if id = "auto" then m.selAudio = invalid else if Left(id, 2) = "a:" then m.selAudio = Int(Val(Mid(id, 3)))
        rememberSeriesAudio()
    else if kind = "subtitle" then
        if id = "auto" then
            m.selSubtitle = invalid
        else if id = "off" then
            m.selSubtitle = -1
        else if Left(id, 2) = "s:" then
            m.selSubtitle = Int(Val(Mid(id, 3)))
        else if Left(id, 3) = "na:" then
            m.global.toast = Tx("This subtitle track's format isn't supported, so it can't be shown.")
            return
        end if
        rememberSeriesSubtitle()
    end if
    updateSelectors()
end sub

' The key this page's series or movie remembers tracks under (SeriesChoice_key), "" before the item.
function pageTrackKey() as string
    if m.item = invalid then return ""
    if m.itemType = "series" then return Str_orEmpty(m.item.content_id)
    if m.itemType = "season" then return Str_orEmpty(m.item.series_id)
    return SeriesChoice_key(m.item.series_id, m.item.content_id)
end function

' Back on top: when a player saved a pick for this series or movie while the page was covered
' (adapted from silo-roku 3ae62aa / #110; Android TV's refreshOnReturn drops the page's own picks
' and takes the playback's), the page's pick of that kind goes back to Auto, whose readout names
' what the server now remembers, so Play does not send the older track. The edition and version
' stay. The details are read again (a pending write is laid over them at once); a track picked on
' the page after this is newer and stays.
sub takePlayerTrackSaves(refreshed as boolean)
    before = m.trackSaveMark
    m.trackSaveMark = invalid
    kinds = SeriesChoice_savedSince(before, SeriesChoice_playerSaveMark(pageTrackKey()))
    if not kinds.audio and not kinds.subtitle then return
    line = "[siku-detail] player saved"
    if kinds.audio then
        line = line + " audio (page pick " + selLabel(m.selAudio) + " -> auto)"
        m.selAudio = invalid
        m.audioPrefKey = ""   ' read the saved series audio again
    end if
    if kinds.subtitle then
        line = line + " subtitle (page pick " + selLabel(m.selSubtitle) + " -> auto)"
        m.selSubtitle = invalid
    end if
    Diag_log(line + "; reading the details again")
    m.startAudioDevice = invalid  ' the output may have changed while the player ran
    m.item = SeriesChoice_overlay(m.item)
    if m.playDetail <> invalid then m.playDetail = SeriesChoice_overlay(m.playDetail)
    if not refreshed then refreshUserState()
    target = selectorTargetId()
    if (m.itemType = "series" or m.itemType = "season") and target <> "" then
        ' The next-up episode's effective fields predate the pick: read them again, keeping the version.
        Api_get("/api/v2/catalog/items/" + Str_urlEncode(target), { image_size: "small" }, "onPlayDetail", { target: target })
    end if
    updateSelectors()
end sub

function selLabel(v as dynamic) as string
    if v = invalid then return "auto"
    return Str_orEmpty(v)
end function

' The series audio the server holds for key, as StartAudio_savedChose reads it: a pick of this
' device still on its way decides; otherwise the GET answer, read once per key.
function audioSavedState(key as string) as dynamic
    if key = "" then return "unknown"
    p = SeriesChoice_pending("audio", key)
    if p <> invalid then
        m.audioPrefKey = ""   ' once it lands, the next readout reads the server again
        if p.body = invalid then return "none"
        return p.body
    end if
    if key <> m.audioPrefKey then
        m.audioPrefKey = key
        m.audioPrefSaved = "unknown"
        m.audioPrefSeq = m.audioPrefSeq + 1
        Api_get("/api/v2/audio-prefs/" + Str_urlEncode(key), {}, "onAudioPref", { key: key, seq: m.audioPrefSeq })
    end if
    return m.audioPrefSaved
end function

sub onAudioPref(event as object)
    resp = Api_result(event)
    ctx = resp.context
    if ctx = invalid or Str_orEmpty(ctx.key) <> m.audioPrefKey or Int(Num_or(ctx.seq, -1)) <> m.audioPrefSeq then return
    state = "unknown"
    if resp.ok and Type(resp.data) = "roAssociativeArray" and resp.data.DoesExist("audio_track_index") then
        m.audioPrefSaved = resp.data
        state = "saved"
    else if resp.ok or resp.status = 404 then
        m.audioPrefSaved = "none"
        state = "none"
    else
        m.audioPrefSaved = "unknown"
    end if
    Diag_log("[siku-detail] saved series audio state=" + state + " status=" + Str_orEmpty(resp.status))
    if m.item <> invalid then updateSelectors()
end sub

function startAudioDevice() as object
    if m.startAudioDevice = invalid then m.startAudioDevice = StartAudio_device()
    return m.startAudioDevice
end function

' The series (or movie) a selector pick is remembered for (Silo Android #680): the episode the
' selectors describe on a series or season page, else this movie or episode; "" for anything else.
function selectorSeriesKey() as string
    d = m.item
    if m.itemType = "series" or m.itemType = "season" then d = m.playDetail
    if d = invalid then return ""
    if Str_orEmpty(d.content_id) <> selectorTargetId() then return ""
    t = LCase(Str_orEmpty(d["type"]))
    if t = "" then t = m.itemType
    if t <> "movie" and t <> "episode" then return ""
    return SeriesChoice_key(d.series_id, d.content_id)
end function

' A selector pick applies to the whole series and the profile's other devices, like a pick in
' the player: a track or Off is saved on the server, Auto deletes the saved choice.
sub rememberSeriesSubtitle()
    key = selectorSeriesKey()
    v = displayVersion()
    if key = "" or v = invalid then return
    if m.selSubtitle = invalid then
        SeriesChoice_saveSubtitle(key, invalid)
    else if m.selSubtitle = -1 then
        SeriesChoice_saveSubtitle(key, SeriesChoice_subtitleOff())
    else
        tracks = Arr_or(v.subtitle_tracks)
        o = Tracks_subtitleOrdinal(tracks, m.selSubtitle)
        if o >= 0 then SeriesChoice_saveSubtitle(key, SeriesChoice_subtitleFromCatalog(tracks[o], m.selSubtitle))
    end if
end sub

sub rememberSeriesAudio()
    key = selectorSeriesKey()
    v = displayVersion()
    if key = "" or v = invalid then return
    if m.selAudio = invalid then
        SeriesChoice_saveAudio(key, invalid)
        return
    end if
    tracks = Arr_or(v.audio_tracks)
    o = Int(m.selAudio)
    if o >= 0 and o < tracks.Count() then SeriesChoice_saveAudio(key, SeriesChoice_audioFromCatalog(tracks[o], o))
end sub

' Adds the selectors' choices to player params when `targetId` is the title they describe.
' The player turns indexes into "file:<id>:audio:<n>" / "file:<id>:subtitle:<n>" ids; Off sends nothing.
sub applySelections(params as object, targetId as string)
    if targetId = "" or targetId <> selectorTargetId() then return
    d = selectorDetail()
    v = displayVersion()
    if v = invalid or d = invalid then return
    fid = Str_orEmpty(v.file_id)
    hasTrack = m.selAudio <> invalid or (m.selSubtitle <> invalid and m.selSubtitle >= 0)
    ' Play starts the file the page shows (Silo Android #899 detailPlaybackFileId): a pick or a
    ' file with picked tracks always, an Auto file unless it is the last played (the player picks
    ' that one itself).
    lastFileId = ""
    if Type(d.user_data) = "roAssociativeArray" then lastFileId = Str_orEmpty(d.user_data.last_file_id)
    sendFid = Edition_playFileId(v, m.selFileId <> "", hasTrack, lastFileId)
    if sendFid <> "" then params.fileId = sendFid
    reason = "last_played"
    if m.selFileId <> "" then
        reason = "pinned"
    else if hasTrack then
        reason = "tracks"
    else if sendFid <> "" then
        reason = "auto"
    end if
    sent = "player"
    if sendFid <> "" then sent = "sent"
    Diag_log("[siku-detail] play file=" + sent + " reason=" + reason + " shown=" + Tracks_versionCompact(v))
    if m.selAudio <> invalid then
        params.audioTrackIndex = m.selAudio
        params.audioTrackId = Tracks_audioId(fid, m.selAudio)
    end if
    if m.selSubtitle <> invalid then
        params.subtitleTrackIndex = m.selSubtitle
        if m.selSubtitle >= 0 then params.subtitleTrackId = Tracks_subtitleId(fid, m.selSubtitle)
    end if
end sub

sub updateToggles()
    m.watchlistBtn.active = membershipOn("watchlist")
    m.favBtn.active = membershipOn("favorite")
end sub

' ---------- Body: layout and zones ----------

sub layoutBody()
    if m.item = invalid then return
    x = 100
    y = m.heroBottom
    gap = 64
    if m.episodesSection.visible then
        m.episodesSection.translation = [x, y]
        y = y + m.episodeRailGeo.sectionH + gap
    end if
    if m.castSection.visible then
        m.castSection.translation = [x, y]
        y = y + 60 + 300 + gap
    end if
    ' The collections row: below Cast & Crew on a series page, below the box set row on a movie page.
    if m.collectionsSection.visible and m.itemType = "series" then
        m.collectionsSection.translation = [x, y]
        y = y + 60 + 364 + gap
    end if
    if m.trailersSection.visible then
        m.trailersSection.translation = [x, y]
        y = y + 60 + 338 + gap
    end if
    if m.boxSetSection.visible then
        m.boxSetSection.translation = [x, y]
        y = y + 60 + 364 + gap
    end if
    if m.collectionsSection.visible and m.itemType <> "series" then
        m.collectionsSection.translation = [x, y]
        y = y + 60 + 364 + gap
    end if
    if m.relatedSection.visible then
        m.relatedSection.translation = [x, y]
        y = y + 60 + 364 + gap
    end if
    if m.detailsSection.visible then
        m.detailsSection.translation = [x, y]
        y = y + 50 + m.detailsBg.height + gap
    end if
    m.pageHeight = y + 140
end sub

' The episode rail at the profile's Poster Size (Silo Android TV tvEpisodeCardWidth().cardScaled()):
' the cards' width and stills grow and shrink, the cell keeps the focused still's headroom
' (EpisodeRail.brs). The scale is the one the cards' badges and watched check use
' (CardOverlay_posterScale), so a card and its badges always agree. Returns true when it changed.
function layoutEpisodeRail() as boolean
    scale = episodeRailScale()
    if Abs(scale - m.episodeRailScale) < 0.001 then return false
    first = m.episodeRailScale < 0
    m.episodeRailScale = scale
    g = EpisodeRail_geometry(scale)
    m.episodeRailGeo = g
    m.episodeRow.translation = [-20, g.rowY]
    m.episodeRow.itemSize = [1840, g.cellH]
    m.episodeRow.rowItemSize = [[g.cardW, g.cellH]]
    m.episodeRow.rowItemSpacing = [[g.spacing, 0]]
    root = m.episodeRow.content
    if root <> invalid then
        for each row in root.getChildren(-1, 0)
            for each node in row.getChildren(-1, 0)
                node.cardInsetY = g.insetY
            end for
        end for
    end if
    if not first then Diag_log(Diag_join(["[siku-detail] episode rail size card=", g.cardW, " still=", g.stillH, " cell=", g.cellH, " scale=", Int(scale * 100 + 0.5), "%"]))
    return not first
end function

' The Poster Size multiplier ShellScreen records (CardOverlays_notePosterScale). Opened without the
' shell (a debug deep link) nothing records it: this page does, from the settings it read itself.
function episodeRailScale() as float
    if not m.global.hasField("cardPosterScale") then
        m.global.addFields({ cardPosterScale: Theme_posterScale() })
        m.ownsPosterScale = true
    else if m.ownsPosterScale = true then
        m.global.cardPosterScale = Theme_posterScale()
    end if
    return CardOverlay_posterScale()
end function

' The rail changed size while the page was built: the sections under it move, focus keeps its zone.
sub relayoutBody()
    if m.item = invalid then return
    current = zoneName()
    layoutBody()
    buildZones()
    i = zoneIndexOf(current)
    if i >= 0 then m.zoneIndex = i
    if current <> "actions" then
        z = m.zones[m.zoneIndex]
        scrollTo(-(z.y - 100))
    end if
end sub

sub buildZones()
    zones = [{ name: "actions", y: 0 }]
    if m.episodesSection.visible then
        sy = m.episodesSection.translation[1]
        if m.chips.Count() > 0 then zones.Push({ name: "chips", y: sy })
        if m.episodes.Count() > 0 then zones.Push({ name: "episodes", y: sy })
        if m.episodesFailed then zones.Push({ name: "episodesRetry", y: sy })
    end if
    if m.castSection.visible then zones.Push({ name: "cast", y: m.castSection.translation[1] })
    collZone = { name: "collections", y: m.collectionsSection.translation[1] }
    if m.collectionsSection.visible and m.itemType = "series" then zones.Push(collZone)
    if m.trailersSection.visible then zones.Push({ name: "trailers", y: m.trailersSection.translation[1] })
    if m.boxSetSection.visible then zones.Push({ name: "boxset", y: m.boxSetSection.translation[1] })
    if m.collectionsSection.visible and m.itemType <> "series" then zones.Push(collZone)
    if m.relatedSection.visible then zones.Push({ name: "related", y: m.relatedSection.translation[1] })
    if m.detailsSection.visible then zones.Push({ name: "details", y: m.detailsSection.translation[1] })
    m.zones = zones
    if m.zoneIndex >= zones.Count() then m.zoneIndex = zones.Count() - 1
end sub

function zoneName() as string
    if m.zones.Count() = 0 then return "actions"
    return m.zones[m.zoneIndex].name
end function

function zoneIndexOf(name as string) as integer
    for i = 0 to m.zones.Count() - 1
        if m.zones[i].name = name then return i
    end for
    return -1
end function

sub focusZone(i as integer, loaded = false as boolean)
    if m.zones.Count() = 0 then return
    m.partsFocused = false
    if i < 0 then i = 0
    if i >= m.zones.Count() then i = m.zones.Count() - 1
    changed = i <> m.zoneIndex
    m.zoneIndex = i
    z = m.zones[i]
    if z.name = "actions" then
        if m.actionButtons.Count() = 0 then layoutActions()
        ' Up from the body, a detail read and every return to the page land on the control last
        ' focused here (by identity: the row rebuilds), else Play.
        focusHeroAction(changed or loaded)
        scrollTo(0)
    else
        if z.name = "chips" then
            if m.chipIndex >= m.chips.Count() then m.chipIndex = 0
            m.chips[m.chipIndex].setFocus(true)
            scrollChips()
        else if z.name = "episodes" then
            m.episodeRow.setFocus(true)
        else if z.name = "episodesRetry" then
            m.episodesRetryBtn.setFocus(true)
        else if z.name = "cast" then
            m.castRow.setFocus(true)
        else if z.name = "trailers" then
            m.trailersRow.setFocus(true)
        else if z.name = "boxset" then
            ' The first time in, the row lands on the film on screen.
            if not m.boxSetEntered and m.boxSetMarked > 0 then m.boxSetRow.jumpToRowItem = [0, m.boxSetMarked]
            m.boxSetEntered = true
            m.boxSetRow.setFocus(true)
        else if z.name = "collections" then
            m.collectionsRow.setFocus(true)
        else if z.name = "related" then
            m.relatedRow.setFocus(true)
        else if z.name = "details" then
            m.detailsBox.setFocus(true)
        end if
        scrollTo(-(z.y - 100))
    end if
end sub

sub scrollTo(targetY as float)
    cur = m.page.translation
    if Abs(cur[1] - targetY) < 1 then return
    m.scrollInterp.keyValue = [[0, cur[1]], [0, targetY]]
    m.scrollAnim.control = "start"
end sub

sub onDetailsFocus()
    m.detailsBg.visible = m.detailsBox.hasFocus()
end sub

' ---------- Seasons and episodes ----------

sub loadSeasons()
    sid = seriesIdOf()
    if sid = "" then return
    m.seasonsFailed = false
    Api_get("/api/v2/catalog/series/" + Str_urlEncode(sid) + "/seasons", LibScope_query({ image_size: "medium", include_artwork: "false" }, m.scope.libraryId), "onSeasons")
end sub

sub onSeasons(event as object)
    resp = Api_result(event)
    if not resp.ok or resp.data = invalid or Type(resp.data) <> "roAssociativeArray" then
        m.seasonsFailed = true
        showEpisodesRetry(Tx("Couldn't load seasons"))
        return
    end if
    ' Specials (season zero) first, then numbered seasons by number (Silo Android #929).
    m.seasons = Seasons_ordered(resp.data.items)
    buildChips()
    ' After a retry the chips zone now sits above the focused Retry button.
    if m.episodesRetryBtn.hasFocus() then m.zoneIndex = zoneIndexOf("episodesRetry")

    ' Initial season: the item's own season, else play_season_number, else a numbered season before
    ' Specials: the first in progress, partly watched or unwatched (Seasons_initial, Silo Android #929).
    sel = invalid
    if m.itemType = "season" or m.itemType = "episode" then sel = m.item.season_number
    if sel = invalid then sel = Seasons_initial(m.seasons, m.item.play_season_number)
    if sel = invalid and m.seasons.Count() > 0 then sel = m.seasons[0].season_number
    specials = 0
    for each s in m.seasons
        if Seasons_isSpecials(s) then specials = specials + 1
    end for
    opens = "none"
    if sel <> invalid then opens = toInt(sel).ToStr()
    Diag_log("[siku-detail] seasons listed=" + m.seasons.Count().ToStr() + " specials_first=" + specials.ToStr() + " opens=" + opens)
    ' A series return that arrived before the seasons did names its own season.
    returnSeason = SeriesReturn_seasonToLoad(m.seriesReturn, invalid, m.seasons)
    if returnSeason >= 0 then sel = returnSeason
    if sel = invalid then
        hideEpisodesRetry()
        m.episodesMsg.text = Tx("No episodes available")
        return
    end if
    selectSeason(toInt(sel))
end sub

function seasonLabel(s as object) as string
    return Seasons_label(s)
end function

sub buildChips()
    m.chipsGroup.removeChildrenIndex(m.chipsGroup.getChildCount(), 0)
    m.chips = []
    x = 0
    for i = 0 to m.seasons.Count() - 1
        s = m.seasons[i]
        chip = m.chipsGroup.createChild("DetailChip")
        chip.text = seasonLabel(s)
        chip.translation = [x, 0]
        chip.addFields({ seasonNumber: toInt(s.season_number) })
        chip.observeField("buttonSelected", "onChipSelected")
        x = x + chip.width + 16
        m.chips.Push(chip)
    end for
    buildZones()
end sub

sub scrollChips()
    if m.chips.Count() = 0 then return
    chip = m.chips[m.chipIndex]
    cx = chip.translation[0]
    offset = m.chipsGroup.translation[0]
    if cx + offset + chip.width > 1820 then offset = 1820 - cx - chip.width
    if cx + offset < 0 then offset = -cx
    m.chipsGroup.translation = [offset, 50]
end sub

sub onChipSelected(event as object)
    chip = event.getRoSGNode()
    ' Picking a season by hand drops a pending series return (Android TV does the same).
    m.seriesReturn = invalid
    selectSeason(chip.seasonNumber)
end sub

sub selectSeason(n as integer)
    m.selectedSeason = n
    ' Browsing another season never moves the series' next-up; only a refresh does.
    m.recomputeNextUp = false
    for i = 0 to m.chips.Count() - 1
        m.chips[i].selected = (m.chips[i].seasonNumber = n)
        if m.chips[i].seasonNumber = n then m.chipIndex = i
    end for
    loadEpisodes(n)
end sub

sub loadEpisodes(n as integer)
    sid = seriesIdOf()
    if sid = "" then return
    if m.episodes.Count() = 0 then
        m.episodesMsg.visible = true
        m.episodesMsg.text = Tx("Loading episodes…")
    end if
    ' Each read carries its season and number: only the newest read for the season on screen may
    ' fill the row (a slow Season 1 answer must not land under the Season 2 chip).
    m.episodesSeq = m.episodesSeq + 1
    Api_get("/api/v2/catalog/series/" + Str_urlEncode(sid) + "/seasons/" + n.ToStr() + "/episodes", LibScope_query(Artwork_query({ image_size: "medium" }, "episodes"), m.scope.libraryId), "onEpisodes", { season: n, seq: m.episodesSeq })
end sub

' The series' episode_labels for its episodes (the page's own detail: a series, season or episode
' of a date-labeled series carries "air_date"; Silo Android #1035).
function seriesEpisodeLabels() as dynamic
    return EpLabel_labelsOf(m.item, invalid)
end function

function airDateText(d as dynamic) as string
    return Time_longDate(d)
end function

sub onEpisodes(event as object)
    resp = Api_result(event)
    if not Paging_isCurrent(resp.context, "season", m.selectedSeason, m.episodesSeq) then return
    if not resp.ok or resp.data = invalid or Type(resp.data) <> "roAssociativeArray" then
        ' A quiet refresh of the season on screen keeps what it shows (Android TV does the same).
        if m.episodes.Count() > 0 and m.episodesShownSeason = m.selectedSeason then
            m.recomputeNextUp = false
            m.seriesReturn = invalid
            return
        end if
        ' Otherwise the row would show another season's episodes: clear it and offer a retry.
        m.episodes = []
        m.episodeRow.content = invalid
        m.episodesShownSeason = invalid
        showEpisodesRetry(Tx("Couldn't load episodes"))
        return
    end if
    m.episodes = Arr_or(resp.data.items)
    m.episodesShownSeason = m.selectedSeason
    hideEpisodesRetry()
    if m.episodes.Count() = 0 then
        m.episodesMsg.visible = true
        m.episodesMsg.text = Tx("No episodes available")
        m.episodeRow.content = invalid
        buildZones()
        return
    end if
    m.episodesMsg.visible = false

    ' Which episode is "current": the episode page's own item, or the series/season next-up.
    if m.itemType = "episode" then
        m.currentEpisodeId = Str_orEmpty(m.item.content_id)
    else if m.nextUp = invalid or m.itemType = "season" or m.recomputeNextUp then
        m.recomputeNextUp = false
        found = invalid
        ' Back from the player: the episode it handed back (the next one once the last was finished).
        if m.seriesReturn <> invalid and m.itemType = "series" then
            idx = SeriesReturn_indexIn(m.seriesReturn, m.episodes)
            if idx >= 0 then
                found = m.episodes[idx]
                Diag_log("[siku-detail] series return selected episode=" + SeriesReturn_tag(m.seriesReturn))
            else
                Diag_log("[siku-detail] series return episode=" + SeriesReturn_tag(m.seriesReturn) + " not in season " + Str_orEmpty(m.selectedSeason) + "; using next-up")
            end if
            m.seriesReturn = invalid
        end if
        playId = Str_orEmpty(m.item.play_content_id)
        if m.itemType = "season" then
            for each s in m.seasons
                if toInt(s.season_number) = m.selectedSeason and not Str_isEmpty(s.play_content_id) then playId = s.play_content_id
            end for
        end if
        if found = invalid then
            ' The row for play_content_id: its own, else the multi-episode row whose video folds it.
            at = EpRange_rowIndex(m.episodes, playId)
            if at >= 0 then found = m.episodes[at]
            if at >= 0 and Str_orEmpty(found.content_id) <> playId then Diag_log("[siku-detail] next-up episode is folded into row=" + Str_orEmpty(found.content_id))
        end if
        if found = invalid then
            ' Fall back to the first unwatched episode, else the first one.
            for each ep in m.episodes
                if found = invalid and (ep.user_data = invalid or ep.user_data.played <> true) then found = ep
            end for
            if found = invalid then found = m.episodes[0]
        end if
        m.nextUp = found
        m.currentEpisodeId = Str_orEmpty(found.content_id)
        updatePrimary()
        loadPlayDetail()
        if m.itemType = "series" then
            m.episodeLine.text = Str_joinDots([EpLabel_of(found, "short", seriesEpisodeLabels()), found.title])
            m.episodeLine.visible = m.episodeLine.text <> ""
            layoutHero()
        end if
    end if

    ' The rail marks the current episode's row, or the multi-episode row whose video plays it.
    markId = m.currentEpisodeId
    markAt = EpRange_rowIndex(m.episodes, markId)
    if markAt >= 0 then markId = Str_orEmpty(m.episodes[markAt].content_id)
    if m.itemType = "episode" then renderEpisodeParts()

    root = CreateObject("roSGNode", "ContentNode")
    row = root.createChild("ContentNode")
    focusIdx = 0
    for i = 0 to m.episodes.Count() - 1
        ep = m.episodes[i]
        ' Spoiler protection drops an unwatched episode's still (Content_cardNode) and description.
        node = Content_cardNode(ep, "landscape")
        node.cardInsetY = m.episodeRailGeo.insetY ' headroom for the lifted still (layoutEpisodeRail)
        node.title = Content_episodeCaptionTitle(ep, seriesEpisodeLabels())
        ' A multi-episode row leads its meta line with "2 episodes" (Silo Android #1098).
        meta = Content_episodeCaptionMeta(airDateText(ep.air_date), toInt(ep.runtime))
        span = EpRange_count(ep)
        if span > 1 then meta = Str_joinDots([TxP("1 episode", "{0} episodes", span), meta])
        node.description = meta ' read by the screen reader
        node.addFields({
            eyebrow: ""
            meta: meta
            synopsis: episodeSynopsis(ep)
            aiTranslated: false
            aiTranslating: false
            isCurrent: Str_orEmpty(ep.content_id) = markId
        })
        node.setFields(episodeTranslationFields(ep))
        if node.isCurrent then focusIdx = i
        row.appendChild(node)
    end for
    m.episodeRow.content = root
    m.episodeRow.jumpToRowItem = [0, focusIdx]
    buildZones()
    trMaybeStart()
end sub

' ---------- Auto translation of the shown season (Silo Android #822, EpisodeTranslation.brs) ----------

' An episode card's translation fields: "Translating description…" while its season's job fills it,
' else the "Translated by AI" glyph for a machine-translated synopsis.
function episodeTranslationFields(ep as object) as object
    translatingId = ""
    if m.trJob <> invalid then translatingId = m.trJob.seasonId
    shown = EpTr_isTranslating(ep.pending_translation_language, seasonContentIdOf(ep.season_number), translatingId)
    label = EpTr_label(shown, overviewMachineTranslated(ep), episodeSynopsis(ep) <> "")
    return { aiTranslating: label = "translating", aiTranslated: label = "translated", synopsis: episodeSynopsis(ep) }
end function

function seasonContentIdOf(n as dynamic) as string
    if n = invalid then return ""
    sn = toInt(n)
    for each s in m.seasons
        if toInt(s.season_number) = sn then return Str_orEmpty(s.content_id)
    end for
    return ""
end function

' The rail's cards follow m.episodes (one card per row, in order) without being rebuilt, so focus stays.
sub trPatchCards()
    root = m.episodeRow.content
    if root = invalid or root.getChildCount() = 0 then return
    row = root.getChild(0)
    n = row.getChildCount()
    if n > m.episodes.Count() then n = m.episodes.Count()
    for i = 0 to n - 1
        row.getChild(i).setFields(episodeTranslationFields(m.episodes[i]))
    end for
end sub

' translateShownSeasonEpisodes: once per (season, language) on a series page in the `auto` on-view mode.
sub trMaybeStart()
    if m.itemType <> "series" or m.selectedSeason = invalid then return
    if m.episodesShownSeason = invalid or m.episodesShownSeason <> m.selectedSeason then return
    lang = EpTr_pendingLanguage(m.episodes)
    if lang = "" then return
    if m.trOnView = "" then
        if not m.trCapAsked then
            m.trCapAsked = true
            Api_get("/api/v2/capabilities/metadata-ai", invalid, "onTrCapability")
        end if
        return
    end if
    if m.trOnView <> "auto" then return
    seasonId = seasonContentIdOf(m.selectedSeason)
    if seasonId = "" then return
    ' One job at a time: a season switched to while another season's job runs is tried when it ends.
    if m.trJob <> invalid then
        if m.trJob.seasonId <> seasonId then
            m.trDeferred = true
            Diag_log(Diag_join(["[siku-detail] translation deferred season=", m.selectedSeason, ": season ", m.trJob.seasonNumber, "'s job runs"]))
        end if
        return
    end if
    key = seasonId + "|" + lang
    if m.trFired.DoesExist(key) then return
    m.trFired[key] = true
    m.trJob = { seasonId: seasonId, seasonNumber: m.selectedSeason, lang: lang, polls: 0 }
    Diag_log(Diag_join(["[siku-detail] translation started season=", m.selectedSeason, " lang=", lang]))
    trPatchCards()
    Api_send("POST", "/api/v2/catalog/items/" + Str_urlEncode(seasonId) + "/translate-description", { "target_language": lang }, "onTrStarted", { seasonId: seasonId })
end sub

sub onTrCapability(event as object)
    resp = Api_result(event)
    ' A failed read means off for this page (an older server has no such route).
    m.trOnView = "off"
    if resp.ok then m.trOnView = EpTr_onView(resp.data)
    Diag_log(Diag_join(["[siku-detail] translation capability on_view=", m.trOnView, " status=", Int(Num_or(resp.status, 0))]))
    trMaybeStart()
end sub

sub onTrStarted(event as object)
    resp = Api_result(event)
    job = m.trJob
    if resp.context = invalid or job = invalid or job.seasonId <> resp.context.seasonId then return
    if not resp.ok or not EpTr_jobAccepted(resp.data, job.seasonId) then
        st = ""
        if Type(resp.data) = "roAssociativeArray" then st = Str_orEmpty(resp.data.status)
        Diag_log(Diag_join(["[siku-detail] translation failed season=", job.seasonNumber, " status=", Int(Num_or(resp.status, 0)), " job=", st]))
        trEnd()
        return
    end if
    trSchedule()
end sub

sub trSchedule()
    job = m.trJob
    steps = EpTr_backoff()
    if job = invalid then return
    if job.polls >= steps.Count() then
        Diag_log(Diag_join(["[siku-detail] translation gave up season=", job.seasonNumber, " after ", job.polls, " re-reads"]))
        trEnd()
        return
    end if
    m.trTimer.duration = steps[job.polls] + 0.0
    m.trTimer.control = "start"
end sub

sub onTrTick()
    job = m.trJob
    if job = invalid or m.trPaused then return
    sid = seriesIdOf()
    if sid = "" then
        trEnd()
        return
    end if
    job.polls = job.polls + 1
    Api_get("/api/v2/catalog/series/" + Str_urlEncode(sid) + "/seasons/" + Str_orEmpty(job.seasonNumber) + "/episodes", LibScope_query(Artwork_query({ image_size: "medium" }, "episodes"), m.scope.libraryId), "onTrPoll", { seasonId: job.seasonId })
end sub

sub onTrPoll(event as object)
    resp = Api_result(event)
    job = m.trJob
    if resp.context = invalid or job = invalid or job.seasonId <> resp.context.seasonId then return
    if not resp.ok or Type(resp.data) <> "roAssociativeArray" then
        ' A transient failure keeps polling.
        trSchedule()
        return
    end if
    fresh = Arr_or(resp.data.items)
    ' The shown season takes the new descriptions in place; a season browsed away from re-reads later.
    if m.episodesShownSeason <> invalid and m.episodesShownSeason = job.seasonNumber then
        byId = {}
        for each ep in fresh
            if Type(ep) = "roAssociativeArray" then byId[Str_orEmpty(ep.content_id)] = ep
        end for
        merged = []
        for each ep in m.episodes
            id = Str_orEmpty(ep.content_id)
            if byId.DoesExist(id) then merged.Push(EpTr_merge(ep, byId[id])) else merged.Push(ep)
        end for
        m.episodes = merged
        trPatchCards()
    end if
    pending = 0
    for each ep in fresh
        if Type(ep) = "roAssociativeArray" and Str_orEmpty(ep.pending_translation_language).Trim() <> "" then pending = pending + 1
    end for
    if pending = 0 then
        Diag_log(Diag_join(["[siku-detail] translation done season=", job.seasonNumber, " after ", job.polls, " re-reads"]))
        trEnd()
        return
    end if
    Diag_log(Diag_join(["[siku-detail] translation poll ", job.polls, " season=", job.seasonNumber, " pending=", pending]))
    trSchedule()
end sub

sub trEnd()
    m.trTimer.control = "stop"
    m.trJob = invalid
    trPatchCards()
    if m.trDeferred then
        m.trDeferred = false
        trMaybeStart()
    end if
end sub

' An episode card's synopsis; spoiler protection may hide it (Spoilers.brs).
function episodeSynopsis(ep as object) as string
    return Spoilers_overview(ep)
end function

sub onEpisodeSelected()
    sel = m.episodeRow.rowItemSelected
    if sel = invalid or sel.Count() < 2 then return
    if sel[1] >= m.episodes.Count() then return
    ep = m.episodes[sel[1]]
    if m.itemType = "series" then
        playEpisode(ep)
    else
        Nav_push("DetailScreen", sameTitleParams({ itemId: ep.content_id, itemType: "episode" }))
    end if
end sub

sub playEpisode(ep as object)
    params = { itemId: Str_orEmpty(ep.content_id), title: Str_orEmpty(ep.title) }
    r = resumeOf(ep)
    if r > 0 then params.startPosition = r
    applySelections(params, params.itemId)
    ThemeMusic_stop()
    Nav_play(params)
end sub

' ---------- Cast, related, details ----------

sub renderCast()
    cast = Arr_or(m.item.cast)
    crew = Arr_or(m.item.crew)
    if cast.Count() = 0 and crew.Count() = 0 then
        m.castSection.visible = false
        return
    end if
    root = CreateObject("roSGNode", "ContentNode")
    row = root.createChild("ContentNode")
    m.castPeople = []
    for each p in cast
        appendPerson(row, p, Str_orEmpty(p.character))
    end for
    for each p in crew
        appendPerson(row, p, Str_orEmpty(p.job))
    end for
    m.castRow.content = root
    m.castSection.visible = true
end sub

sub appendPerson(row as object, p as object, role as string)
    node = row.createChild("ContentNode")
    Content_ensureFields(node)
    node.title = Str_orEmpty(p.name)
    node.subtitle = role
    node.description = role ' read by the screen reader
    node.cardStyle = "circle"
    node.cardInsetY = 32
    node.HDPosterUrl = Url_resolve(p.photo_url)
    node.contentId = Str_orEmpty(p.person_id)
    node.itemType = "person"
    node.raw = p
    m.castPeople.Push(p)
end sub

sub onCastSelected()
    sel = m.castRow.rowItemSelected
    if sel = invalid or sel.Count() < 2 or m.castPeople = invalid then return
    if sel[1] >= m.castPeople.Count() then return
    p = m.castPeople[sel[1]]
    if Str_isEmpty(p.person_id) then return
    Nav_push("PersonScreen", { personId: Str_orEmpty(p.person_id), name: Str_orEmpty(p.name) })
end sub

sub onSimilar(event as object)
    resp = Api_result(event)
    if not resp.ok or resp.data = invalid then return
    items = Arr_or(resp.data.items)
    m.similar = items
    if items.Count() = 0 then return
    if m.itemType = "series" then m.relatedHeader.text = Tx("Recommended Series") else m.relatedHeader.text = Tx("Related Movies")
    m.relatedRow.content = Content_rows([{ id: "similar", title: "", style: "poster", items: items }], 32)
    m.relatedSection.visible = true
    layoutBody()
    buildZones()
end sub

sub onRelatedSelected()
    sel = m.relatedRow.rowItemSelected
    if sel = invalid or sel.Count() < 2 or m.similar = invalid then return
    if sel[1] >= m.similar.Count() then return
    card = m.similar[sel[1]]
    if m.chainLeaving = true then return
    currentId = Str_orEmpty(m.top.params.itemId)
    chainStart = Str_orEmpty(m.top.params.chainStartId)
    picked = Str_orEmpty(card.content_id)
    if m.item <> invalid and picked = Str_orEmpty(m.item.content_id) then picked = currentId
    action = Nav_chainAction(currentId, chainStart, picked)
    Diag_log(Diag_join(["[siku-detail] more like this pick action=", action]))
    if action = "ignore" then return
    ' One move per page: a second Select that lands while this page is leaving opens nothing.
    m.chainLeaving = true
    if action = "back" then
        Nav_close()
    else if action = "replace" then
        Nav_replace("DetailScreen", chainParams(picked, card, chainStart))
    else
        Nav_push("DetailScreen", chainParams(picked, card, currentId))
    end if
end sub

' A More Like This pick's page params: the picked card seeds it (Nav_detailSeed).
function chainParams(picked as string, card as object, chainStartId as string) as object
    p = { itemId: picked, itemType: Str_orEmpty(card.type), chainStartId: chainStartId }
    seed = Nav_detailSeed(card, picked)
    if seed <> invalid then p.seed = seed
    return p
end function

' ---------- Box set row (Silo Android #646, TvBoxSetRow / loadMovieBoxSet) ----------

' Only a movie asks, and only while some library has box sets on (the shell's library list), so
' servers without box sets are never asked. GET /api/v2/catalog/items/{id}/box-set answers
' {"box_set": {...}} or {} for a movie in none.
sub loadMovieBoxSet()
    if m.item = invalid or m.itemType <> "movie" then return
    if not m.global.hasField("boxSetsAvailable") then
        ' Opened without the shell (a deep link): ask for the library list once.
        if m.boxSetLibsAsked <> true then
            m.boxSetLibsAsked = true
            Api_get("/api/v2/user/libraries", invalid, "onBoxSetLibraries")
        end if
        return
    end if
    if m.global.boxSetsAvailable <> true then return
    q = Artwork_query({ image_size: "medium" }, "similar", Theme_posterScale())
    lib = Str_orEmpty(m.top.params.libraryId)
    if lib <> "" then q.library_id = lib
    id = Str_orEmpty(m.item.content_id)
    Api_get("/api/v2/catalog/items/" + Str_urlEncode(id) + "/box-set", q, "onMovieBoxSet", { itemId: id })
end sub

sub onBoxSetLibraries(event as object)
    resp = Api_result(event)
    if not resp.ok or Type(resp.data) <> "roAssociativeArray" then return
    if not m.global.hasField("boxSetsAvailable") then m.global.addFields({ boxSetsAvailable: false })
    m.global.boxSetsAvailable = BoxSet_anyEnabled(resp.data.items)
    loadMovieBoxSet()
end sub

sub onMovieBoxSet(event as object)
    resp = Api_result(event)
    if m.item = invalid or resp.context = invalid or resp.context.itemId <> Str_orEmpty(m.item.content_id) then return
    if not resp.ok or Type(resp.data) <> "roAssociativeArray" then
        Diag_log(Diag_join(["[siku-boxsets] movie box set read failed status=", Int(Num_or(resp.status, 0))]))
        return
    end if
    bsd = resp.data.box_set
    had = m.boxSetSection.visible
    if Type(bsd) <> "roAssociativeArray" or Arr_or(bsd.items).Count() = 0 then
        m.movieBoxSet = invalid
        m.boxSetSection.visible = false
    else
        m.movieBoxSet = bsd
        renderBoxSetRow()
        m.boxSetSection.visible = true
    end if
    Diag_log(Diag_join(["[siku-boxsets] movie box set row shown=", m.boxSetSection.visible]))
    if had <> m.boxSetSection.visible then relayoutKeepingZone()
end sub

' As many films as fit across the screen at the row's poster size, less one slot for Explore all;
' BoxSet_rowWindow picks which.
sub renderBoxSetRow()
    bsd = m.movieBoxSet
    items = []
    for each it in Arr_or(bsd.items)
        if Type(it) = "roAssociativeArray" then items.Push(it)
    end for
    currentId = Str_orEmpty(m.item.content_id)
    currentIndex = -1
    for i = 0 to items.Count() - 1
        if Str_orEmpty(items[i].content_id) = currentId then currentIndex = i
    end for
    w = Int(176 * Theme_posterScale())
    slots = Int((1720 + 40) / (w + 40))
    if slots < 2 then slots = 2
    win = BoxSet_rowWindow(items.Count(), currentIndex, slots - 1)
    m.boxSetHeader.text = Str_orEmpty(bsd.title)
    root = CreateObject("roSGNode", "ContentNode")
    row = root.createChild("ContentNode")
    m.boxSetShown = []
    m.boxSetMarked = -1
    for i = win[0] to win[1] - 1
        node = Content_cardNode(items[i], "poster")
        node.cardInsetY = 32
        if i = currentIndex then
            node.addFields({ markedBadge: "THIS FILM" })
            m.boxSetMarked = m.boxSetShown.Count()
        end if
        row.appendChild(node)
        m.boxSetShown.Push(items[i])
    end for
    explore = row.createChild("ContentNode")
    Content_ensureFields(explore)
    explore.addFields({ exploreAll: true })
    explore.contentId = "explore:box_set"
    explore.itemType = "explore_all"
    explore.cardStyle = "poster"
    explore.cardInsetY = 32
    explore.title = Tx("Explore all")
    explore.description = Str_orEmpty(bsd.title)
    m.boxSetRow.rowItemSize = [[w, 396]]
    focused = -1
    rf = m.boxSetRow.rowItemFocused
    if m.boxSetRow.content <> invalid and rf <> invalid and rf.Count() > 1 then focused = rf[1]
    m.boxSetRow.content = root
    if focused > 0 and focused <= m.boxSetShown.Count() then m.boxSetRow.jumpToRowItem = [0, focused]
end sub

sub onBoxSetRowSelected()
    sel = m.boxSetRow.rowItemSelected
    if sel = invalid or sel.Count() < 2 or m.movieBoxSet = invalid then return
    idx = sel[1]
    lib = Str_orEmpty(m.top.params.libraryId)
    if idx >= m.boxSetShown.Count() then
        Diag_log("[siku-boxsets] explore all from a movie page")
        Nav_push("BoxSetScreen", BoxSet_screenParams(m.movieBoxSet, lib))
        return
    end if
    movie = m.boxSetShown[idx]
    id = Str_orEmpty(movie.content_id)
    if id = "" or id = Str_orEmpty(m.item.content_id) then return
    ThemeMusic_stop()
    Nav_push("DetailScreen", { itemId: id, itemType: Str_orEmpty(movie["type"]), libraryId: lib })
end sub

' ---------- Collections the title is in (Silo Android #1007, ItemCollections.brs) ----------

' Reads the search capabilities, then (only when they advertise item_collections) the collections
' holding a movie or series. On every load and every return to the page, as Android TV's
' loadCollections: the capability belongs to whichever server and profile is current, so it is read
' each time rather than kept. A failed read of either keeps the row on screen.
sub loadItemCollections()
    if m.item = invalid or not ItemColl_asks(m.itemType) then return
    m.collSeq = m.collSeq + 1
    ctx = { itemId: Str_orEmpty(m.item.content_id), seq: m.collSeq }
    Api_call({ method: "GET", path: "/api/v2/catalog/search/capabilities", timeout: 10, context: ctx }, "onItemCollectionsCaps")
end sub

' Whether an answer still belongs to the read in flight for the page on screen.
function collAnswerCurrent(resp as object) as boolean
    if m.item = invalid or resp.context = invalid then return false
    return resp.context.seq = m.collSeq and resp.context.itemId = Str_orEmpty(m.item.content_id)
end function

sub onItemCollectionsCaps(event as object)
    resp = Api_result(event)
    if not collAnswerCurrent(resp) then return
    if not resp.ok or Type(resp.data) <> "roAssociativeArray" then
        Diag_log(Diag_join(["[siku-detail] collections capability read failed status=", Int(Num_or(resp.status, 0)), "; keeping the row"]))
        return
    end if
    supported = ItemColl_supported(resp.data)
    word = Session_boolWord(supported)
    if m.collCapsWord <> word then
        m.collCapsWord = word
        Diag_log("[siku-detail] collections capability item_collections=" + word)
    end if
    if not supported then
        ' An older server (or one that dropped the read): no row.
        m.collRaw = invalid
        showCollectionsRow(invalid, 0)
        return
    end if
    q = Artwork_query({ image_size: "medium" }, "similar", Theme_posterScale())
    lib = Str_orEmpty(m.top.params.libraryId)
    if lib <> "" then q.library_id = lib
    Api_get(itemPath() + "/collections", q, "onItemCollections", resp.context)
end sub

sub onItemCollections(event as object)
    resp = Api_result(event)
    if not collAnswerCurrent(resp) then return
    read = invalid
    if resp.ok then read = ItemColl_read(resp.data)
    if read = invalid then
        Diag_log(Diag_join(["[siku-detail] collections read failed status=", Int(Num_or(resp.status, 0)), "; keeping the row"]))
        return
    end if
    m.collRaw = ItemColl_row(read)
    applyItemCollections()
end sub

' The libraries this Roku shows the profile: the shell's (ShellScreen publishes them once read),
' else the ones this page read itself (opened without the shell).
function collLibraries() as object
    if m.global.hasField("collectionLibraries") then
        v = m.global.collectionLibraries
        if v <> invalid and Type(v) = "roAssociativeArray" then
            if CollRows_isBool(v.known) then
                if v.known then return v
            end if
        end if
    end if
    if m.collLibs <> invalid then return m.collLibs
    return { known: false, libs: {} }
end function

' Draws the last read's row once the libraries its server collections need are known. Until then
' the row on screen stays (Android TV keeps it when the library list cannot be read).
sub applyItemCollections()
    raw = m.collRaw
    shown = collLibraries()
    if ItemColl_needsLibraries(raw) and shown.known <> true then
        if not m.collLibsAsked then
            m.collLibsAsked = true
            Diag_log("[siku-detail] collections wait for the library list")
            Api_get("/api/v2/user/libraries", invalid, "onItemCollectionsLibraries")
        end if
        return
    end if
    row = ItemColl_forTv(raw, shown)
    showCollectionsRow(row, ItemColl_heldCount(raw, row))
end sub

sub onItemCollectionsLibraries(event as object)
    resp = Api_result(event)
    if not resp.ok or Type(resp.data) <> "roAssociativeArray" then
        ' A later load asks again.
        m.collLibsAsked = false
        Diag_log(Diag_join(["[siku-detail] collections library list read failed status=", Int(Num_or(resp.status, 0)), "; keeping the row"]))
        return
    end if
    m.collLibs = { known: true, libs: CollRows_libraryMap(Settings_withoutHiddenLibraries(Arr_or(resp.data.items))) }
    if m.collRaw <> invalid then applyItemCollections()
end sub

' Puts the row on screen (or takes it off), keeping the focused card when the same row is redrawn.
sub showCollectionsRow(row as dynamic, held as integer)
    had = m.collectionsSection.visible
    sig = FormatJson(row)
    if sig = m.collSig then return
    m.collSig = sig
    Diag_log(ItemColl_rowLog(row, held))
    m.collRow = row
    if row = invalid then
        m.collShown = []
        m.collectionsSection.visible = false
        m.collectionsRow.content = invalid
    else
        renderCollectionsRow(row)
        m.collectionsSection.visible = true
    end if
    if had <> m.collectionsSection.visible then relayoutKeepingZone()
end sub

sub renderCollectionsRow(row as object)
    m.collectionsHeader.text = ItemColl_heading(row)
    root = CreateObject("roSGNode", "ContentNode")
    rowNode = root.createChild("ContentNode")
    m.collShown = []
    if row.kind = "preview" then
        for each it in row.items
            node = Content_cardNode(it, "poster")
            node.cardInsetY = 32
            rowNode.appendChild(node)
            m.collShown.Push({ what: "title", card: it })
        end for
        explore = rowNode.createChild("ContentNode")
        Content_ensureFields(explore)
        explore.addFields({ exploreAll: true })
        explore.contentId = "explore:collection"
        explore.itemType = "explore_all"
        explore.cardStyle = "poster"
        explore.cardInsetY = 32
        explore.title = Tx("Explore all")
        explore.description = Str_orEmpty(row.collection.title)
        m.collShown.Push({ what: "explore", card: row.collection })
    else
        s = m.global.session
        names = invalid
        if m.global.hasField("profileNames") then names = m.global.profileNames
        cards = CollRows_withCaptions(row.cards, CollRows_profileNames(s, names), s.profileId, true)
        for each c in cards
            node = Content_cardNode(c, "poster")
            node.cardInsetY = 32
            rowNode.appendChild(node)
            m.collShown.Push({ what: "collection", card: c })
        end for
    end if
    focused = -1
    rf = m.collectionsRow.rowItemFocused
    if m.collectionsRow.content <> invalid and rf <> invalid and rf.Count() > 1 then focused = rf[1]
    m.collectionsRow.content = root
    if focused > 0 and focused < m.collShown.Count() then m.collectionsRow.jumpToRowItem = [0, focused]
end sub

' A row appeared or went: the sections under it move, focus keeps the zone it was in (the row moving
' in or out shifts the indexes).
sub relayoutKeepingZone()
    layoutBody()
    current = zoneName()
    buildZones()
    i = zoneIndexOf(current)
    if i >= 0 then m.zoneIndex = i
end sub

' A preview title opens its page without the page's library (a collection's titles can live in
' other libraries, as on the collection's own page); a collection card or Explore all opens the
' collection's page as a Home card does (CollRows_openParams: a server collection in its own
' library, a personal one without one). Back returns to the card (the RowList keeps its focus).
sub onCollectionsRowSelected()
    sel = m.collectionsRow.rowItemSelected
    if sel = invalid or sel.Count() < 2 then return
    idx = sel[1]
    if idx < 0 or idx >= m.collShown.Count() then return
    e = m.collShown[idx]
    ThemeMusic_stop()
    if e.what = "title" then
        id = Str_orEmpty(e.card.content_id)
        Diag_log("[siku-detail] collections title opened")
        Nav_openItem(id, Str_orEmpty(e.card["type"]), e.card)
        return
    end if
    params = CollRows_openParams(e.card, "", "", "", "", collLibraries().libs)
    Diag_log("[siku-detail] collections opened from=" + e.what + " kind=" + params.collectionKind + " library=" + Str_orEmpty(params.libraryId))
    Nav_push("LibraryScreen", params)
end sub

' ---------- Trailers & More (TvDetailTrailersSection, silo-android #640 / #641) ----------

sub renderTrailers()
    t = m.itemType
    m.trailers = []
    if t = "movie" or t = "series" or t = "season" or t = "episode" then m.trailers = Trailer_entries(m.item)
    m.trailerBtn.visible = primaryTrailerIndex() >= 0
    layoutActions()
    if m.trailers.Count() = 0 then
        m.trailersSection.visible = false
        return
    end if
    root = CreateObject("roSGNode", "ContentNode")
    row = root.createChild("ContentNode")
    for each e in m.trailers
        node = row.createChild("ContentNode")
        Content_ensureFields(node)
        node.addFields({ playGlyph: true })
        node.title = e.title
        node.subtitle = e.subtitle
        node.description = e.subtitle ' read by the screen reader
        node.cardStyle = "landscape"
        node.cardInsetY = 32
        node.HDPosterUrl = e.thumbUrl
        node.contentId = e.key
        node.itemType = "trailer"
    end for
    m.trailersRow.content = root
    m.trailersSection.visible = true
end sub

sub onTrailerSelected()
    sel = m.trailersRow.rowItemSelected
    if sel = invalid or sel.Count() < 2 or sel[1] >= m.trailers.Count() then return
    openTrailerEntry(m.trailers[sel[1]])
end sub

sub openTrailerEntry(e as object)
    if e.isLocal then
        playExtra(e)
    else
        openYouTube(e)
    end if
end sub

' The Trailer button (a Siku addition; Android TV has only the row): the first local trailer, else
' the first YouTube trailer, else a teaser (local first). Featurettes and clips don't count.
function primaryTrailerIndex() as integer
    for each wanted in ["trailer", "teaser"]
        for each localFirst in [true, false]
            for i = 0 to m.trailers.Count() - 1
                e = m.trailers[i]
                if e.isLocal = localFirst and LCase(Str_orEmpty(e.raw.kind).Trim()) = wanted then return i
            end for
        end for
    end for
    return -1
end function

sub onTrailerButton()
    i = primaryTrailerIndex()
    if i >= 0 then openTrailerEntry(m.trailers[i])
end sub

' A local extra plays in Siku's player from the beginning, like Android TV's onPlay(..., "extra",
' 0.0): no resume, and the player offers no next episode or Up Next for it.
sub playExtra(e as object)
    ex = e.raw
    params = { itemId: Str_orEmpty(ex.content_id), title: e.title, itemType: "extra", source: "extra", startPosition: 0 }
    fid = Str_orEmpty(ex.file_id)
    if fid <> "" then params.fileId = fid
    d = Num_or(ex.duration_seconds, 0)
    if d > 0 then params.durationSeconds = d
    Diag_log("[siku-trailer] play local extra " + params.itemId + " file=" + fid)
    ThemeMusic_stop()
    Nav_play(params)
end sub

' YouTube trailers go to the YouTube channel; Roku has no WebView, and streaming YouTube in Siku
' would need stream extraction, which YouTube's terms forbid.
sub openYouTube(e as object)
    if m.ytTask <> invalid then return
    m.ytEntry = e
    Diag_log("[siku-trailer] open YouTube video=" + e.videoId)
    m.global.toast = Tx("Opening YouTube…")
    task = CreateObject("roSGNode", "YouTubeLaunchTask")
    task.request = { videoId: e.videoId, title: e.title }
    task.observeField("result", "onYouTubeResult")
    m.ytTask = task
    task.control = "RUN"
end sub

' Only arrives when the hand-off did not happen (a launch exits Siku).
sub onYouTubeResult(event as object)
    r = event.getData()
    if m.ytTask <> invalid then m.ytTask.unobserveField("result")
    m.ytTask = invalid
    e = m.ytEntry
    if e = invalid or Type(r) <> "roAssociativeArray" then return
    msg = Tx("Siku couldn't open the YouTube channel on this Roku.")
    if r.outcome = "not_installed" then msg = Tx("The YouTube channel isn't installed on this Roku.")
    msg = msg + " " + Tx("Scan the code or open the link on your phone to watch it.")
    m.ytDialog.videoTitle = e.title
    m.ytDialog.message = msg
    m.ytDialog.url = Trailer_watchUrl(e.videoId)
    m.ytDialog.visible = true
    m.ytDialog.setFocus(true)
end sub

sub onYouTubeDialogDismissed()
    m.ytDialog.visible = false
    focusZone(m.zoneIndex)
end sub

sub renderDetails()
    it = m.item
    rows = []
    d = crewNames("Director")
    if d.Count() > 0 then rows.Push([Tx("Director"), joinNames(d, 4)])
    w = crewNames("Writer")
    label = Tx("Writer")
    if w.Count() = 0 then
        w = crewNames("Screenplay")
        label = Tx("Written by")
    end if
    if w.Count() > 0 then rows.Push([label, joinNames(w, 4)])
    s = namesOf(it.studios)
    if s.Count() > 0 then rows.Push([Tx("Studio"), joinNames(s, 3)])
    n = namesOf(it.networks)
    if n.Count() > 0 then rows.Push([Tx("Network"), joinNames(n, 3)])
    c = namesOf(it.countries)
    if c.Count() > 0 then rows.Push([Tx("Country"), joinNames(c, 3)])
    g = namesOf(it.genres)
    if g.Count() > 0 then rows.Push([Tx("Genres"), joinNames(g, 6)])
    ' A date that cannot be read leaves its row out instead of showing an empty value.
    for each pair in [[Tx("Released"), it.release_date], [Tx("First Aired"), it.first_air_date], [Tx("Last Aired"), it.last_air_date]]
        dateText = airDateText(pair[1])
        if dateText <> "" then rows.Push([pair[0], dateText])
    end for

    m.factRows.removeChildrenIndex(m.factRows.getChildCount(), 0)
    if rows.Count() = 0 then
        m.detailsSection.visible = false
        return
    end if
    y = 0
    for each r in rows
        if Str_orEmpty(r[1]) <> "" then
            l = m.factRows.createChild("Label")
            l.text = r[0]
            l.translation = [0, y]
            l.width = 240
            l.color = "0xEDEDED9E"
            lf = CreateObject("roSGNode", "Font")
            lf.uri = "pkg:/fonts/Inter-medium.otf"
            lf.size = 24
            l.font = lf
            v = m.factRows.createChild("Label")
            v.text = r[1]
            v.translation = [260, y - 3]
            v.width = 1130
            v.wrap = true
            v.maxLines = 2
            v.color = "0xEDEDEDFF"
            vf = CreateObject("roSGNode", "Font")
            vf.uri = "pkg:/fonts/Inter-regular.otf"
            vf.size = 27
            v.font = vf
            h = Label_height(v)
            if h < 36 then h = 36
            y = y + h + 16
        end if
    end for
    m.detailsBg.height = y + 48 - 16
    m.detailsSection.visible = true
end sub

' ---------- Actions ----------

function playTargetId() as string
    if m.itemType = "series" or m.itemType = "season" then
        if m.nextUp <> invalid then return Str_orEmpty(m.nextUp.content_id)
        if not Str_isEmpty(m.item.play_content_id) then return m.item.play_content_id
        if m.episodes.Count() > 0 then return Str_orEmpty(m.episodes[0].content_id)
        return ""
    end if
    return Str_orEmpty(m.item.content_id)
end function

function playTitle() as string
    if (m.itemType = "series" or m.itemType = "season") and m.nextUp <> invalid then return Str_orEmpty(m.nextUp.title)
    return Str_orEmpty(m.item.title)
end function

sub onPlay()
    if m.item = invalid then return ' a card seed: Play waits for the detail
    id = playTargetId()
    if id = "" then
        m.global.toast = Tx("Nothing to play yet")
        return
    end if
    params = { itemId: id, title: playTitle() }
    r = playResume()
    if r > 0 then
        params.startPosition = r
    else
        ' A saved position in another cut must not be resumed by the server either.
        if m.itemType = "series" or m.itemType = "season" then it = m.nextUp else it = m.item
        if resumeOf(it) > 0 then params.startPosition = 0
    end if
    applySelections(params, id)
    ThemeMusic_stop()
    Nav_play(params)
end sub

sub onStartOver()
    if m.item = invalid then return
    id = playTargetId()
    if id = "" then return
    params = { itemId: id, title: playTitle(), startPosition: 0 }
    applySelections(params, id)
    ThemeMusic_stop()
    Nav_play(params)
end sub

sub onWatchlistToggle()
    toggleMembership("watchlist")
end sub

sub onFavoriteToggle()
    toggleMembership("favorite")
end sub

' ---------- Watchlist and Favorites writes ----------
' The button changes at once; the toast waits for the server. One write per list is in flight at a
' time: a press meanwhile is kept and sent when the first answers (the latest press wins), so two
' quick presses can never reach the server out of order. A refused write puts the button back to
' the last state the server confirmed and toasts its reason, as the card menus do (Silo Android
' #706); Android TV's membership writes behave the same way (PersonalDataRepository.memberships).

function membershipField(kind as string) as string
    if kind = "watchlist" then return "in_watchlist"
    return "is_favorite"
end function

function membershipOn(kind as string) as boolean
    st = m.item.user_state
    if Type(st) <> "roAssociativeArray" then return false
    v = st[membershipField(kind)]
    t = Type(v)
    if t <> "roBoolean" and t <> "Boolean" then return false
    return v
end function

sub setMembership(kind as string, value as boolean)
    if Type(m.item.user_state) <> "roAssociativeArray" then m.item.user_state = {}
    m.item.user_state[membershipField(kind)] = value
    updateToggles()
end sub

sub toggleMembership(kind as string)
    if m.item = invalid then return
    if m.memberWrites = invalid then m.memberWrites = {}
    w = m.memberWrites[kind]
    desired = not membershipOn(kind)
    if w <> invalid and w.inFlight then
        ' Never compare a possibly-invalid value with a boolean (pitfall 16): hasPending says.
        w.hasPending = true
        w.pending = desired
        setMembership(kind, desired)
        return
    end if
    m.memberWrites[kind] = { inFlight: false, hasPending: false, pending: false, confirmed: not desired }
    setMembership(kind, desired)
    sendMembership(kind, desired)
end sub

sub sendMembership(kind as string, value as boolean)
    w = m.memberWrites[kind]
    w.inFlight = true
    w.hasPending = false
    method = "DELETE"
    if value then method = "PUT"
    path = "/api/v2/favorites/"
    if kind = "watchlist" then path = "/api/v2/watchlist/"
    id = Str_orEmpty(m.item.content_id)
    Api_call({ method: method, path: path + Str_urlEncode(id), context: { kind: kind, value: value, contentId: id } }, "onMembershipWritten")
end sub

sub onMembershipWritten(event as object)
    resp = Api_result(event)
    ctx = resp.context
    if ctx = invalid or m.memberWrites = invalid or m.item = invalid then return
    if Str_orEmpty(ctx.contentId) <> Str_orEmpty(m.item.content_id) then return
    kind = Str_orEmpty(ctx.kind)
    w = m.memberWrites[kind]
    if w = invalid then return
    w.inFlight = false
    value = ctx.value = true
    hasPending = w.hasPending = true
    pending = w.pending = true
    w.hasPending = false
    if resp.ok then
        w.confirmed = value
        m.global.homeDirty = true
        ' A press made meanwhile that changes the outcome goes next; its answer brings the toast.
        if hasPending and pending <> value then
            sendMembership(kind, pending)
            return
        end if
        m.global.toast = membershipToast(kind, value)
        return
    end if
    Diag_log(Diag_join(["[siku-detail] ", kind, " write failed status=", Int(Num_or(resp.status, 0)), " pending=", hasPending]))
    ' Back to what the server last confirmed, and say why.
    setMembership(kind, w.confirmed)
    if not m.global.hasField("toastSeconds") then m.global.addFields({ toastSeconds: 0.0 })
    m.global.toastSeconds = 5.0
    m.global.toast = membershipFailureText(kind, value, resp)
end sub

function membershipToast(kind as string, value as boolean) as string
    if kind = "watchlist" then
        if value then return Tx("Added to Watchlist")
        return Tx("Removed from Watchlist")
    end if
    if value then return Tx("Added to Favorites")
    return Tx("Removed from Favorites")
end function

' "Couldn't add to Watchlist. <the server's reason>" (or "Try again.").
function membershipFailureText(kind as string, value as boolean, resp as dynamic) as string
    head = Tx("Couldn't remove from Favorites.")
    if kind = "watchlist" and value then
        head = Tx("Couldn't add to Watchlist.")
    else if kind = "watchlist" then
        head = Tx("Couldn't remove from Watchlist.")
    else if value then
        head = Tx("Couldn't add to Favorites.")
    end if
    return head + " " + Api_reasonText(resp, Tx("Try again."))
end function

function isPlayed() as boolean
    if m.item.user_state <> invalid and m.item.user_state.played = true then return true
    if m.item.user_data <> invalid and m.item.user_data.played = true then return true
    return false
end function

' "Mark Movie Watched" / "Mark Series Unwatched" (whole phrases, so each language words them).
function markItemLabel(watched as boolean) as string
    t = m.itemType
    if watched then
        if t = "series" then return Tx("Mark Series Watched")
        if t = "season" then return Tx("Mark Season Watched")
        if t = "episode" then return Tx("Mark Episode Watched")
        if t = "movie" then return Tx("Mark Movie Watched")
        return Tx("Mark Watched")
    end if
    if t = "series" then return Tx("Mark Series Unwatched")
    if t = "season" then return Tx("Mark Season Unwatched")
    if t = "episode" then return Tx("Mark Episode Unwatched")
    if t = "movie" then return Tx("Mark Movie Unwatched")
    return Tx("Mark Unwatched")
end function

' The selected season's entry in m.seasons, or invalid.
function selectedSeasonEntry() as dynamic
    if m.selectedSeason = invalid then return invalid
    for each s in m.seasons
        if toInt(s.season_number) = m.selectedSeason then return s
    end for
    return invalid
end function

' A season shuffles only when it has two or more playable episodes.
function canShuffleSeason() as boolean
    n = 0
    for each ep in m.episodes
        if toInt(ep.season_number) = m.selectedSeason and Arr_or(ep.files).Count() > 0 then n = n + 1
    end for
    return n > 1
end function

sub onMore()
    acts = []
    ' Shuffle leads the menu (shuffle-api-v2.md): the series, then the season on screen.
    if seriesIdOf() <> "" and Shuffle_supports("series") then
        acts.Push({ id: "shuffle_series", label: Tx("Shuffle Series") })
    end if
    season = selectedSeasonEntry()
    if season <> invalid and not Str_isEmpty(season.content_id) and Shuffle_supports("season") and canShuffleSeason() then
        acts.Push({ id: "shuffle_season", label: TxF("Shuffle {0}", [seasonLabel(season)]) })
    end if
    if isPlayed() then
        acts.Push({ id: "unwatched", label: markItemLabel(false) })
    else
        acts.Push({ id: "watched", label: markItemLabel(true) })
    end if
    ' A series page also marks the season on screen (Android TV TvItemDetailScreen "season-watched":
    ' "Mark Season 2 Watched" for the selected season when it has episodes).
    if m.itemType = "series" and season <> invalid and not Str_isEmpty(season.content_id) and seasonHasEpisodes(season) then
        if seasonPlayed(season) then
            acts.Push({ id: "season_unwatched", label: TxF("Mark {0} Unwatched", [seasonLabel(season)]) })
        else
            acts.Push({ id: "season_watched", label: TxF("Mark {0} Watched", [seasonLabel(season)]) })
        end if
    end if
    if membershipOn("favorite") then
        acts.Push({ id: "favorite", label: Tx("Remove from Favorites") })
    else
        acts.Push({ id: "favorite", label: Tx("Add to Favorites") })
    end if
    if membershipOn("watchlist") then
        acts.Push({ id: "watchlist", label: Tx("Remove from Watchlist") })
    else
        acts.Push({ id: "watchlist", label: Tx("Add to Watchlist") })
    end if
    if m.itemType = "episode" then
        seasonId = ""
        seasonEntry = invalid
        for each s in m.seasons
            if toInt(s.season_number) = toInt(m.item.season_number) then
                seasonId = Str_orEmpty(s.content_id)
                seasonEntry = s
            end if
        end for
        if seasonId <> "" then
            ' Season zero is Specials, labelled as its chip is (Silo Android #931).
            goLabel = TxF("Go to Season {0}", [Str_orEmpty(m.item.season_number)])
            if Seasons_isSpecials(seasonEntry) then goLabel = Tx("Go to Specials")
            acts.Push({ id: "season", label: goLabel })
        end if
    end if
    if (m.itemType = "episode" or m.itemType = "season") and not Str_isEmpty(m.item.series_id) then
        acts.Push({ id: "series", label: Tx("Go to Series") })
    end if
    m.menuKind = "more"
    m.menu.title = Tx("More Actions")
    m.menu.actions = acts
    m.menu.visible = true
    m.menu.setFocus(true)
end sub

' Whether a flag in a season or episode's user_data / user_state is set (never compares invalid
' with a boolean, pitfall 16).
function playedFlag(obj as dynamic) as boolean
    if Type(obj) <> "roAssociativeArray" then return false
    for each k in ["user_data", "user_state"]
        st = obj[k]
        if Type(st) = "roAssociativeArray" then
            t = Type(st.played)
            if (t = "roBoolean" or t = "Boolean") and st.played then return true
        end if
    end for
    return false
end function

function seasonHasEpisodes(season as object) as boolean
    if Num_or(season.episode_count, 0) > 0 then return true
    for each ep in m.episodes
        if toInt(ep.season_number) = toInt(season.season_number) then return true
    end for
    return false
end function

' A season reads as watched when the server says so, else when every loaded episode of it is.
function seasonPlayed(season as object) as boolean
    if playedFlag(season) then return true
    n = 0
    for each ep in m.episodes
        if toInt(ep.season_number) = toInt(season.season_number) then
            if not playedFlag(ep) then return false
            n = n + 1
        end if
    end for
    return n > 0
end function

' POST / DELETE /api/v2/watched/{id} for a season or an episode of this page; the answer refreshes
' the page (onWatchedWritten) or says why the server refused.
sub writeWatched(contentId as string, watched as boolean, scope as string)
    if contentId = "" then return
    method = "DELETE"
    if watched then method = "POST"
    Diag_log(Diag_join(["[siku-detail] mark ", scope, " watched=", watched]))
    Api_call({ method: method, path: "/api/v2/watched/" + Str_urlEncode(contentId), context: { watched: watched, scope: scope } }, "onWatchedWritten")
    m.global.homeDirty = true
end sub

' The Options (*) key on an episode card opens its menu (Android TV's episode card actions:
' Mark Episode Watched / Unwatched).
sub openEpisodeMenu()
    idx = -1
    sel = m.episodeRow.rowItemFocused
    if sel <> invalid and sel.Count() >= 2 then idx = sel[1]
    if idx < 0 or idx >= m.episodes.Count() then return
    ep = m.episodes[idx]
    m.episodeMenuId = Str_orEmpty(ep.content_id)
    if m.episodeMenuId = "" then return
    acts = []
    if playedFlag(ep) then
        acts.Push({ id: "ep_unwatched", label: Tx("Mark Episode Unwatched") })
    else
        acts.Push({ id: "ep_watched", label: Tx("Mark Episode Watched") })
    end if
    acts.Push({ id: "ep_open", label: Tx("Go to Episode") })
    m.menuKind = "episode"
    m.menu.title = Str_joinDots([EpLabel_of(ep, "short", seriesEpisodeLabels()), Str_orEmpty(ep.title)])
    m.menu.actions = acts
    m.menu.visible = true
    m.menu.setFocus(true)
end sub

sub onEpisodeMenuChosen(id as string)
    epId = Str_orEmpty(m.episodeMenuId)
    if id = "ep_watched" or id = "ep_unwatched" then
        writeWatched(epId, id = "ep_watched", "episode")
    else if id = "ep_open" and epId <> "" then
        Nav_push("DetailScreen", sameTitleParams({ itemId: epId, itemType: "episode" }))
    end if
end sub

sub onShuffleStarted(event as object)
    resp = Api_result(event)
    Shuffle_play(resp)
end sub

sub closeMenu()
    m.menu.visible = false
    focusZone(m.zoneIndex)
end sub

sub onMenuDismissed()
    closeMenu()
end sub

sub onMenuChosen()
    id = m.menu.chosen
    closeMenu()
    if m.menuKind = "episode" then
        onEpisodeMenuChosen(id)
        return
    end if
    if m.menuKind <> "more" then
        onSelectorChosen(m.menuKind, id)
        return
    end if
    cid = Str_urlEncode(Str_orEmpty(m.item.content_id))
    if id = "shuffle_series" then
        Shuffle_start("series", seriesIdOf(), "onShuffleStarted")
    else if id = "shuffle_season" then
        season = selectedSeasonEntry()
        if season <> invalid then Shuffle_start("season", Str_orEmpty(season.content_id), "onShuffleStarted")
    else if id = "watched" or id = "unwatched" then
        if m.item.user_state = invalid then m.item.user_state = {}
        if id = "watched" then
            Api_call({ method: "POST", path: "/api/v2/watched/" + cid, context: { watched: true } }, "onWatchedWritten")
            m.item.user_state.played = true
        else
            Api_call({ method: "DELETE", path: "/api/v2/watched/" + cid, context: { watched: false } }, "onWatchedWritten")
            m.item.user_state.played = false
        end if
        if m.item.user_data <> invalid then m.item.user_data.played = (id = "watched")
        m.global.homeDirty = true
    else if id = "season_watched" or id = "season_unwatched" then
        season = selectedSeasonEntry()
        if season <> invalid then writeWatched(Str_orEmpty(season.content_id), id = "season_watched", "season")
    else if id = "favorite" then
        onFavoriteToggle()
    else if id = "watchlist" then
        onWatchlistToggle()
    else if id = "series" then
        Nav_push("DetailScreen", sameTitleParams({ itemId: Str_orEmpty(m.item.series_id), itemType: "series" }))
    else if id = "season" then
        for each s in m.seasons
            if toInt(s.season_number) = toInt(m.item.season_number) then
                Nav_push("DetailScreen", sameTitleParams({ itemId: Str_orEmpty(s.content_id), itemType: "season" }))
            end if
        end for
    end if
end sub

' Once the watched write has landed, refetch the item and its episodes: their watched flags and
' the next-up episode change with it (refreshing before the write could read the old state). A
' refused write says why (Silo Android #706); the refetch puts the server's state back.
sub onWatchedWritten(event as object)
    resp = Api_result(event)
    if not resp.ok then
        if resp.error <> invalid then print "[Api] "; resp.status; " "; resp.error.title
        head = Tx("Couldn't mark as unwatched.")
        if resp.context <> invalid and resp.context.watched = true then head = Tx("Couldn't mark as watched.")
        if not m.global.hasField("toastSeconds") then m.global.addFields({ toastSeconds: 0.0 })
        m.global.toastSeconds = 5.0
        m.global.toast = head + " " + Api_reasonText(resp, Tx("Try again."))
    else if resp.context <> invalid and resp.context.watched = true then
        m.global.toast = Tx("Marked as Watched")
    else
        m.global.toast = Tx("Marked as Unwatched")
    end if
    if m.item <> invalid then refreshUserState()
end sub

' The first seasons or episodes request failed: say so and put a focusable Retry button there.
sub showEpisodesRetry(msg as string)
    rowHadFocus = m.episodeRow.hasFocus()
    m.episodesFailed = true
    m.episodesMsg.visible = true
    m.episodesMsg.text = msg
    m.episodesRetryBtn.visible = true
    buildZones()
    if rowHadFocus then focusZone(zoneIndexOf("episodesRetry"))
end sub

sub hideEpisodesRetry()
    if not m.episodesFailed then return
    hadFocus = m.episodesRetryBtn.hasFocus()
    m.episodesFailed = false
    m.episodesRetryBtn.visible = false
    buildZones()
    ' Focus moves to what replaced the button: the episode row, or the season chips.
    if hadFocus then
        zi = zoneIndexOf("episodes")
        if zi < 0 then zi = zoneIndexOf("chips")
        if zi < 0 then zi = 0
        focusZone(zi)
    end if
end sub

' Retry: the seasons when they never loaded, else the selected season's episodes.
sub retryEpisodes()
    m.episodesMsg.text = Tx("Loading episodes…")
    if m.seasonsFailed or m.selectedSeason = invalid then
        loadSeasons()
    else
        loadEpisodes(m.selectedSeason)
    end if
end sub

' ---------- Keys ----------

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    if m.menu.visible or m.ytDialog.visible then return true
    if m.item = invalid then
        if key = "back" then return false
        return true
    end if
    z = zoneName()
    if m.partsFocused then return onPartsKey(key)
    if key = "up" and z = "actions" and m.partsRow.visible and m.partChips.Count() > 0 then
        focusParts()
        return true
    end if
    if key = "down" then
        if m.zoneIndex < m.zones.Count() - 1 then focusZone(m.zoneIndex + 1)
        return true
    else if key = "up" then
        if m.zoneIndex > 0 then focusZone(m.zoneIndex - 1)
        return true
    else if key = "left" or key = "right" then
        delta = 1
        if key = "left" then delta = -1
        if z = "actions" then
            ni = m.actionIndex + delta
            if ni >= 0 and ni < m.actionButtons.Count() then
                m.actionIndex = ni
                m.actionButtons[ni].setFocus(true)
                m.heroFocus = HeroFocus_remember(m.item.content_id, m.actionButtons[ni].id)
            end if
            return true
        else if z = "chips" then
            ni = m.chipIndex + delta
            if ni >= 0 and ni < m.chips.Count() then
                m.chipIndex = ni
                m.chips[ni].setFocus(true)
                scrollChips()
            end if
            return true
        end if
        ' Row lists handle their own horizontal movement; swallow the overflow.
        return true
    else if key = "OK" then
        if z = "details" then return true
        return false
    else if key = "play" then
        onPlay()
        return true
    else if key = "options" and z = "episodes" and m.episodeRow.hasFocus() then
        openEpisodeMenu()
        return true
    end if
    return false
end function

' ---------- Multi-episode videos (Silo Android #1098, adapted from silo-roku 4a3b767; EpisodeRange.brs) ----------
' An episode page whose own row's video plays several episodes names the range on its episode line
' with the count, and, when the episodes' descriptions differ, offers a tab per episode under the
' description (Up from the actions; focus selects: the tab's title and description show). A later
' episode of such a video (it has no row: opened from search or a link) shows "Part of {code} ·
' {title}" there instead; OK opens the row's page.

sub renderEpisodeParts()
    m.partsRow.removeChildrenIndex(m.partsRow.getChildCount(), 0)
    m.partChips = []
    m.parts = []
    m.partOfId = ""
    m.rangeLine = ""
    id = Str_orEmpty(m.item.content_id)
    if m.rangeLineFor <> id then m.partIndex = 0
    m.rangeLineFor = id
    own = invalid
    for each ep in m.episodes
        if ep <> invalid and Str_orEmpty(ep.content_id) = id then own = ep
    end for
    if own <> invalid and EpRange_end(own) >= 0 then
        last = EpRange_end(own)
        n = EpRange_count(own)
        m.rangeLine = Str_joinDots([EpLabel_code(own.season_number, own.episode_number, "short", last), Str_orEmpty(m.item.title), TxP("1 episode", "{0} episodes", n)])
        parts = EpRange_parts(own)
        tabs = EpRange_partsDiffer(parts)
        if tabs then
            m.parts = parts
            if m.partIndex >= parts.Count() then m.partIndex = 0
            x = 0
            for i = 0 to parts.Count() - 1
                chip = m.partsRow.createChild("DetailChip")
                chip.height = 44
                chip.padX = 20
                chip.fontSize = 22
                chip.text = TxF("E{0}", [parts[i].number.ToStr()])
                chip.translation = [x, 0]
                x = x + chip.width + 12
                m.partChips.Push(chip)
            end for
        else
            m.partIndex = 0
        end if
        Diag_log("[siku-detail] episode range episodes=" + n.ToStr() + " tabs=" + LCase(tabs.ToStr()))
    else
        m.partIndex = 0
        at = EpRange_anchorIndex(m.episodes, id)
        if at >= 0 then
            row = m.episodes[at]
            code = TxF("S{0}·E{1}–E{2}", [Str_orEmpty(row.season_number), Str_orEmpty(row.episode_number), EpRange_end(row).ToStr()])
            chip = m.partsRow.createChild("DetailChip")
            chip.height = 44
            chip.padX = 20
            chip.fontSize = 22
            chip.text = TxF("Part of {0} · {1}", [code, Str_orEmpty(row.title)])
            chip.observeField("buttonSelected", "onPartOfSelected")
            m.partChips.Push(chip)
            m.partOfId = Str_orEmpty(row.content_id)
            Diag_log("[siku-detail] episode is part of a multi-episode video row=" + m.partOfId)
        end if
    end if
    m.partsRow.visible = m.partChips.Count() > 0
    if m.partsFocused and not m.partsRow.visible then focusZone(zoneIndexOf("actions"))
    applyEpisodePart()
    layoutHero()
end sub

' The episode line, description and AI mark for the selected tab (the page's own for the first).
sub applyEpisodePart()
    if m.item = invalid or m.rangeLineFor <> Str_orEmpty(m.item.content_id) then return
    if m.rangeLine <> "" then m.episodeLine.text = m.rangeLine
    for i = 0 to m.partChips.Count() - 1
        m.partChips[i].selected = m.parts.Count() > 0 and i = m.partIndex
    end for
    if m.parts.Count() > 0 and m.partIndex > 0 and m.partIndex < m.parts.Count() then
        part = m.parts[m.partIndex]
        m.episodeLine.text = Str_joinDots([EpLabel_code(m.item.season_number, part.number, "short"), part.title])
        shown = AA_copy(m.item)
        shown.overview = part.overview
        m.overview.text = heroOverviewText(shown)
        m.aiMarker.visible = m.overview.text <> "" and part.machineTranslated
    else
        m.overview.text = heroOverviewText(m.item)
        m.aiMarker.visible = m.overview.text <> "" and overviewMachineTranslated(m.item)
    end if
    m.overview.visible = m.overview.text <> ""
    m.episodeLine.visible = m.episodeLine.text <> ""
end sub

sub focusParts()
    if m.partChips.Count() = 0 then return
    if m.partIndex >= m.partChips.Count() then m.partIndex = 0
    m.partsFocused = true
    m.partChips[m.partIndex].setFocus(true)
    scrollTo(0)
end sub

function onPartsKey(key as string) as boolean
    if key = "down" then
        focusZone(zoneIndexOf("actions"))
        return true
    else if key = "left" or key = "right" then
        delta = 1
        if key = "left" then delta = -1
        ni = m.partIndex + delta
        if ni >= 0 and ni < m.partChips.Count() then
            m.partIndex = ni
            m.partChips[ni].setFocus(true)
            if m.parts.Count() > 0 then
                applyEpisodePart()
                layoutHero()
                m.partChips[ni].setFocus(true)
            end if
        end if
        return true
    else if key = "back" then
        return false
    else if key = "play" then
        onPlay()
        return true
    end if
    return true
end function

sub onPartOfSelected()
    if m.partOfId = "" then return
    Diag_log("[siku-detail] part of link opened row=" + m.partOfId)
    Nav_push("DetailScreen", sameTitleParams({ itemId: m.partOfId, itemType: "episode" }))
end sub

' A title logo that fails to load gives way to the text title (Silo Android #1267, DetailTitleLogo):
' the page is never left without its name.
sub onDetailLogoStatus()
    if m.logo.loadStatus <> "failed" or not m.logo.visible then return
    Diag_log("[siku-detail] title logo failed to load; showing the title text")
    m.logo.visible = false
    m.titleLabel.visible = true
    layoutHero()
end sub
