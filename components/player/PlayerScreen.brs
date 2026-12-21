' Video player: v3 sequenced playback pipeline, custom controls, HUD, skip markers and Up Next.
' See PlayerScreen.xml for the contract and docs/api-spec.md §8 for the protocol.
' SPDX-License-Identifier: AGPL-3.0-or-later

sub init()
    ' The viewer's subtitle pick in this session, handed to the next episode of the same series
    ' (TvPlayerViewModel's manual selection): { key, off } or { key, signature }. A pick also goes
    ' to the server for the whole series (SeriesChoice.brs); this covers one that has not landed.
    m.carriedSubtitle = invalid
    m.seriesKey = ""
    m.video = m.top.findNode("video")
    m.videoFrame = m.top.findNode("videoFrame")
    m.focusSink = m.top.findNode("focusSink")
    m.bufferingGroup = m.top.findNode("bufferingGroup")
    m.bufferSpinner = m.top.findNode("bufferSpinner")
    m.feedbackGroup = m.top.findNode("feedbackGroup")
    m.feedbackLabel = m.top.findNode("feedbackLabel")
    m.controls = m.top.findNode("controls")
    m.titleLabel = m.top.findNode("titleLabel")
    m.epTag = m.top.findNode("epTag")
    m.scrubber = m.top.findNode("scrubber")
    m.transport = m.top.findNode("transport")
    m.skipBackBtn = m.top.findNode("skipBackBtn")
    m.playPauseBtn = m.top.findNode("playPauseBtn")
    m.skipFwdBtn = m.top.findNode("skipFwdBtn")
    m.upNextBtn = m.top.findNode("upNextBtn")
    m.subtitlesBtn = m.top.findNode("subtitlesBtn")
    m.tuneBtn = m.top.findNode("tuneBtn")
    m.closeBtn = m.top.findNode("closeBtn")
    m.skipGroup = m.top.findNode("skipGroup")
    m.skipBtn = m.top.findNode("skipBtn")
    m.skippedCaption = m.top.findNode("skippedCaption")
    m.hud = m.top.findNode("hud")
    m.hudTabsGroup = m.top.findNode("hudTabs")
    m.hudBg = m.top.findNode("hudBg")
    m.hudRing = m.top.findNode("hudRing")
    m.hudRowsGroup = m.top.findNode("hudRows")
    m.upNext = m.top.findNode("upNext")
    m.unEyebrow = m.top.findNode("unEyebrow")
    m.unSeries = m.top.findNode("unSeries")
    m.unEpisode = m.top.findNode("unEpisode")
    m.unMeta = m.top.findNode("unMeta")
    m.unOverview = m.top.findNode("unOverview")
    m.unPlayBtn = m.top.findNode("unPlayBtn")
    m.unPickBtn = m.top.findNode("unPickBtn")
    m.unKeepBtn = m.top.findNode("unKeepBtn")
    m.unBackBtn = m.top.findNode("unBackBtn")
    m.unStopBtn = m.top.findNode("unStopBtn")
    m.unScope = m.top.findNode("unScope")
    m.unScopeBg = m.top.findNode("unScopeBg")
    m.unScopeLabel = m.top.findNode("unScopeLabel")
    m.upNextPanel = m.top.findNode("upNextPanel")
    m.unBackdropGroup = m.top.findNode("unBackdropGroup")
    m.unBackdrop = m.top.findNode("unBackdrop")
    m.onDeckGroup = m.top.findNode("onDeck")
    m.onDeckRow = m.top.findNode("onDeckRow")
    m.errorGroup = m.top.findNode("errorGroup")
    m.errorLabel = m.top.findNode("errorLabel")
    m.errorReport = m.top.findNode("errorReport")
    m.retryBtn = m.top.findNode("retryBtn")
    m.errorCloseBtn = m.top.findNode("errorCloseBtn")
    m.picker = m.top.findNode("picker")
    m.progressTimer = m.top.findNode("progressTimer")
    m.hideTimer = m.top.findNode("hideTimer")
    m.feedbackTimer = m.top.findNode("feedbackTimer")
    m.countdownTimer = m.top.findNode("countdownTimer")
    m.holdTimer = m.top.findNode("holdTimer")
    m.refreshTimeout = m.top.findNode("refreshTimeout")
    m.stopTimeout = m.top.findNode("stopTimeout")
    m.skipTimer = m.top.findNode("skipTimer")
    m.skipClock = CreateObject("roTimespan")
    m.skipApplying = false
    m.renditionTimer = m.top.findNode("renditionTimer")
    m.subsCheckTimer = m.top.findNode("subsCheckTimer")
    m.subsLoadTimer = m.top.findNode("subsLoadTimer")
    m.subsLoading = m.top.findNode("subsLoading")

    m.di = CreateObject("roDeviceInfo")
    m.started = false
    m.hsDebugDone = false
    m.voiceDebugDone = false
    m.autoAdvances = 0   ' consecutive Up Next countdowns that played by themselves (Still Watching Prompt)
    ' The running shuffle this player plays picks from ({id, latest, exhausted}); invalid outside a
    ' shuffle. It outlives resetPlaybackState() because it spans every chained pick.
    m.shuffle = invalid
    m.upNextButtons = []
    ' Series playback return (Silo Android #802, SeriesReturn.brs): who launched this player, and
    ' the episode the series page below should select, recorded as the player closes.
    m.launchIdentity = SeriesReturn_identity(m.global.session)
    m.seriesReturn = invalid
    resetPlaybackState()

    m.video.observeField("state", "onVideoState")
    m.video.observeField("position", "onVideoPosition")
    m.video.observeField("duration", "onVideoDuration")
    ' Buffering percentage and the buffered-ahead segment. Both fields exist on a Roku Video
    ' node; the simulator's does not have them, so they are guarded.
    m.bufferLabel = m.top.findNode("bufferLabel")
    m.bufferedEnd = -1.0
    if m.video.hasField("bufferingStatus") then m.video.observeField("bufferingStatus", "onBufferingStatus")
    if m.video.hasField("downloadedSegment") then m.video.observeField("downloadedSegment", "onDownloadedSegment")
    m.progressTimer.observeField("fire", "onProgressTick")
    m.hideTimer.observeField("fire", "hideControls")
    m.feedbackTimer.observeField("fire", "hideFeedback")
    m.countdownTimer.observeField("fire", "onCountdownTick")
    m.holdTimer.observeField("fire", "onHoldTick")
    m.refreshTimeout.observeField("fire", "onTokenRefreshed")
    m.stopTimeout.observeField("fire", "finishClose")
    m.skipTimer.observeField("fire", "onSkipTick")
    m.renditionTimer.observeField("fire", "onRenditionTimeout")
    ' SubtitleSelect.brs: the settle check of a selection, "Loading subtitles…", and captions hidden
    ' while the controls or the panel show (Video.suppressCaptions).
    m.subsCheckTimer.observeField("fire", "Subs_onCheck")
    m.subsLoadTimer.observeField("fire", "Subs_onLoadTimer")
    m.subsSettled = false
    m.subsSettleArmed = false
    m.subsReselected = false
    m.controls.observeField("visible", "Subs_updateCaptions")
    m.hud.observeField("visible", "Subs_updateCaptions")
    ' In-manifest subtitle tracks (an HLS WebVTT rendition) appear here once the stream is parsed.
    if m.video.hasField("availableSubtitleTracks") then m.video.observeField("availableSubtitleTracks", "onAvailableSubtitles")

    m.skipBackBtn.observeField("buttonSelected", "onSkipBack")
    m.playPauseBtn.observeField("buttonSelected", "togglePlay")
    m.skipFwdBtn.observeField("buttonSelected", "onSkipForward")
    m.upNextBtn.observeField("buttonSelected", "onUpNextButton")
    m.subtitlesBtn.observeField("buttonSelected", "onSubtitlesButton")
    m.tuneBtn.observeField("buttonSelected", "onTuneButton")
    m.closeBtn.observeField("buttonSelected", "viewerExit")
    m.skipBtn.observeField("buttonSelected", "onSkipPill")
    m.unPlayBtn.observeField("buttonSelected", "onPlayNowButton")
    m.unPickBtn.observeField("buttonSelected", "pickAnother")
    m.unKeepBtn.observeField("buttonSelected", "keepWatching")
    m.unBackBtn.observeField("buttonSelected", "viewerExit")
    m.onDeckRow.observeField("rowItemSelected", "onOnDeckSelected")
    m.unStopBtn.observeField("buttonSelected", "stopShuffling")
    m.retryBtn.observeField("buttonSelected", "retry")
    m.errorCloseBtn.observeField("buttonSelected", "viewerExit")
    m.picker.observeField("chosen", "onPickerChosen")
    m.picker.observeField("dismissed", "onPickerDismissed")
    AiLive_init()
    Subs_init()
    Bufq_init()
    Trickplay_init()
    HoldSeek_init()
    m.scrubber.observeField("puckX", "placeScrubPreview")
    Remote_init()
    Recovery_init()
end sub

' State for one playback attempt (reset again when Up Next chains to another episode).
sub resetPlaybackState()
    m.watch = invalid
    m.fileId = ""
    m.version = invalid
    m.plan = invalid
    m.sessionId = ""
    m.sequence = 0
    m.stopId = ""
    m.attemptId = m.di.GetRandomUUID()
    m.retriedInstall = false
    m.timelineOffset = 0.0
    m.duration = 0.0
    m.planDuration = 0.0   ' the plan's source.duration_seconds (early-end check)
    m.earlyEndAt = -1.0    ' where the last early end stopped (Recovery_earlyEndAction)
    m.endedEarly = false   ' the stream ended early twice at one point: the end, but not finished
    m.position = 0.0
    m.isPaused = false
    m.markers = []
    m.markersFileId = ""   ' the file m.markers belong to
    if m.markerTicket = invalid then m.markerTicket = 0
    m.markerTicket = m.markerTicket + 1
    m.chapters = []
    m.subtitleTracks = []
    m.subtitleIndex = -1
    m.pendingSubtitleTrackId = ""
    m.qualityPref = PlaybackCaps_qualityPreference()   ' the session's preference: the saved one, then a pick
    m.pickedCap = invalid      ' a Quality menu rung's own cap (PlaybackCaps_pickedCap)
    m.prevPickedCap = invalid
    m.prevQualityPref = invalid
    m.lastRequestBody = invalid   ' the start/replan body the current plan answered (diagnostics)
    m.replanKind = ""             ' "quality" | "output": what the pending replan was for
    m.replanPending = false       ' a replan answer is on its way (voice commands wait for it)
    Replan_reset()                ' the queue of intents waiting for it (PlayerReplanFence.brs)
    m.skipOffer = invalid          ' SkipOffer.brs: the skip pills' state, built at the first marker check
    m.skipShownKey = ""            ' the pill drawn (range key, timed or not), "" while hidden
    m.skipTimerOn = false
    if m.skipTimer <> invalid then m.skipTimer.control = "stop"
    if m.skipGroup <> invalid then m.skipGroup.visible = false
    m.nextEpisode = invalid
    m.nextIsEpisode = true
    m.onDeck = []
    m.upNextCompact = false
    m.upNextPaired = false
    m.seriesTitle = ""
    m.shuffleRefreshed = false
    m.shuffleAdvancing = false
    m.shufflePicking = false
    m.forceSubtitlesOff = false
    m.explicitSubtitleId = ""
    m.remuxRecoveryTried = false
    m.renditionWanted = false          ' the selected track is an HLS rendition not yet found on the Video node
    m.renditionRecoveryTried = false   ' failure_recovery (subtitle_hls_rendition_failed) asked once per playback
    m.renditionSidecars = false        ' every-track renditions given up for this playback: rows mount as sidecars
    m.nativeSubsOff = false            ' an MKV's own tracks given up for this playback (Roku did not list one)
    m.subsHold = false                 ' the mount draws no captions until its first selection is checked
    m.renditionTimerArmed = false
    if m.renditionTimer <> invalid then m.renditionTimer.control = "stop"
    m.pendingAudioIndex = -1
    m.chosenAudioIndex = -1
    m.plannedAudioApplied = true
    m.forcedDolbyWarned = false
    m.upNextShown = false
    m.upNextDismissed = false
    ' Playback crossed the closing credits or reached the end of this item (Silo Android #994). Opening
    ' Up Next by hand and Keep Watching never set it (the series page moves on to the next episode only
    ' after it).
    m.reachedCreditsOrEnd = false
    m.upNextDue = false            ' playback crossed the Show Next Up point and the card has not opened yet
    m.countdown = -1
    m.markerPrefs = invalid        ' { mode, credits }: the skip settings, read at the first active marker
    m.nextUpPromptSecs = invalid   ' playback.next_up_prompt_seconds, read at the first check (checkUpNext)
    m.countdownToEnd = false   ' the Up Next countdown is the playback time left (advances at the stream's end)
    m.scrubbing = false
    m.scrubPos = 0.0
    m.holdTicks = 0
    m.controlsZone = "transport"
    m.transportIndex = 1
    m.hudTab = 0
    m.hudFocus = "tabs"
    m.hudRow = 0     ' the focused row: an index into m.hudSpecs (every row of the pane)
    m.hudTop = 0     ' the first row shown: a pane shows at most hudMaxRows() rows and scrolls
    m.hudRows = []   ' the row nodes shown, for m.hudSpecs[m.hudTop ..]
    m.hudTabs = []
    m.hudChoices = []
    m.pickerKind = ""
    m.closing = false
    m.finished = false
    m.resumeAfterStart = invalid
    m.mountPlayed = false       ' the mounted plan has reported "playing" (onVideoPosition trusts readings then)
    m.pauseAfterStart = false   ' a re-anchored seek made while paused stays paused once the new plan plays
    m.waitingForToken = false
    m.tokenAction = ""
    m.mountToken = ""
    m.renewals = 0        ' new sessions started for this playback after the server lost one
    m.renew = invalid     ' the renewal being started: { at, audioId, subtitleTrackId, paused }
    SeekReanchor_reset()
    if m.subs <> invalid then Subs_resetPlayback()
    if m.bq <> invalid then Bufq_resetPlayback()
    if m.hs <> invalid then HoldSeek_stop()
    if m.tp <> invalid then Trickplay_reset()
    Recovery_reset()
end sub

' ---------- Lifecycle ----------

sub onScreenShown()
    if not m.started then
        m.started = true
        startPipeline()
        return
    end if
    if m.closing then
        ' Covered while playing (onScreenHidden stopped the video and closed the server session):
        ' there is nothing left to resume, so the player leaves instead of showing a dead screen
        ' whose keys are all swallowed.
        Diag_log("[siku-playback] player shown again after it was closed; leaving")
        m.stopTimeout.control = "stop"
        m.focusSink.setFocus(true)
        Nav_close(m.seriesReturn)
        return
    end if
    restoreFocus()
end sub

sub restoreFocus()
    if m.errorGroup.visible then
        m.retryBtn.setFocus(true)
    else if m.picker.visible then
        m.picker.setFocus(true)
    else if m.subsDialog.visible then
        m.subsDialog.setFocus(true)
    else if m.upNext.visible then
        focusUpNext()
    else if m.hud.visible then
        focusHud()
    else if m.controls.visible then
        focusControls()
    else if m.bufqPill.visible then
        m.bufqFocused = true
        m.bufqPrimary.setFocus(true)
    else if m.skipGroup.visible and m.skipBtn.visible then
        m.skipBtn.setFocus(true)
    else
        m.focusSink.setFocus(true)
    end if
end sub

' ---------- Pipeline ----------

sub startPipeline()
    ' Series audio/subtitle picks that have not reached the server yet go out first.
    SeriesChoice_flush()
    m.remuxRecoveryTried = false
    m.forcedDolbyWarned = false
    m.pendingAudioIndex = -1
    m.chosenAudioIndex = -1
    PlaybackCaps_reprobe()
    p = m.top.params
    if p = invalid then p = {}
    m.itemId = Str_orEmpty(p.itemId)
    ' A detail page's local extra (trailer, featurette): no resume, next episode, Up Next or On Deck.
    m.isExtra = LCase(Str_orEmpty(p.itemType)) = "extra" or LCase(Str_orEmpty(p.source)) = "extra"
    ' A shuffle pick: remember the shuffle (and the Shuffle the start returned, so the first pick's
    ' `next` is known without another read).
    if not Str_isEmpty(p.shuffleId) then
        if m.shuffle = invalid or m.shuffle.id <> p.shuffleId then m.shuffle = { id: Str_orEmpty(p.shuffleId), latest: p.shuffle, exhausted: false }
    end if
    m.forceSubtitlesOff = p.subtitleTrackIndex <> invalid and p.subtitleTrackIndex = -1
    m.errorGroup.visible = false
    setBuffering(true)
    m.focusSink.setFocus(true)
    m.titleLabel.text = Str_orEmpty(p.title)
    if m.itemId = "" then
        PlaybackError_show("1004", { detail: Tx("Nothing to play.") })
        return
    end if
    ' Naming the file makes the server fill that version's on-demand markers (Silo Android #527).
    q = { image_size: "medium" }
    if not Str_isEmpty(p.fileId) then q.file_id = Str_orEmpty(p.fileId)
    Api_get("/api/v2/watch/" + Str_urlEncode(m.itemId), q, "onWatch")
end sub

sub retry()
    ' Try again continues where playback stopped, in the file and with the tracks that were playing
    ' (no second Rewind on Resume); an error before anything played keeps the launch parameters.
    p = AA_copy(m.top.params)
    if p = invalid then p = {}
    if m.position > 0 then
        p.startPosition = m.position
        p.skipResumeRewind = true
    end if
    if m.fileId <> "" then p.fileId = m.fileId
    if m.plan <> invalid and m.fileId <> "" then
        sel = m.plan.selected_tracks
        audioId = ""
        if Type(sel) = "roAssociativeArray" and Type(sel.audio) = "roAssociativeArray" then
            audioId = Str_orEmpty(sel.audio.id)
            if audioId = "" and sel.audio.index <> invalid then audioId = Tracks_audioId(m.fileId, Int(Num_or(sel.audio.index, 0)))
        end if
        if m.chosenAudioIndex >= 0 then audioId = Tracks_audioId(m.fileId, m.chosenAudioIndex)
        if audioId <> "" then
            p.audioTrackId = audioId
            p.audioTrackIndex = invalid
        end if
        keepSub = m.pendingSubtitleTrackId
        if keepSub = "" then keepSub = Subs_selectedTrackId()
        if keepSub <> "" then
            p.subtitleTrackId = keepSub
            p.subtitleTrackIndex = invalid
        else if m.mountPlayed then
            ' Subtitles were off on screen: they stay off.
            p.subtitleTrackId = invalid
            p.subtitleTrackIndex = -1
        end if
    end if
    Diag_log("[siku-playback] try again at " + Int(m.position).ToStr() + " s file=" + m.fileId)
    m.errorGroup.visible = false
    stopSession()
    m.video.control = "stop"
    m.top.params = p
    resetPlaybackState()
    startPipeline()
end sub

sub onWatch(event as object)
    resp = Api_result(event)
    if m.closing then return
    p = m.top.params
    w = invalid
    if resp.ok and Type(resp.data) = "roAssociativeArray" then w = resp.data
    if w = invalid and m.isExtra and not Str_isEmpty(p.fileId) then
        ' An extra may have no watch detail of its own; the start needs only its file id.
        Diag_log("[siku-trailer] watch detail unavailable for extra (status " + Str_orEmpty(resp.status) + "); starting file " + Str_orEmpty(p.fileId))
        w = { content_id: m.itemId, "type": "extra", title: Str_orEmpty(p.title), versions: [] }
    end if
    if w = invalid then
        PlaybackError_show("1004", { detail: Api_errorText(resp) })
        return
    end if
    ' A series pick this device made that has not landed yet is laid over the server's answer.
    w = SeriesChoice_overlay(w)
    m.watch = w
    m.seriesKey = ""
    wt = LCase(Str_orEmpty(w.type))
    if not m.isExtra and (wt = "movie" or wt = "episode") then m.seriesKey = SeriesChoice_key(w.series_id, w.content_id)
    ' An episode whose series is unknown remembers nothing: keyed by the episode, no other episode
    ' would read it (TvPlayerViewModel.trackChoiceKey).
    if wt = "episode" and Str_isEmpty(w.series_id) then m.seriesKey = ""
    ' A carried pick only applies within the series (or movie) it was made in.
    if m.carriedSubtitle <> invalid and m.carriedSubtitle.key <> m.seriesKey then m.carriedSubtitle = invalid
    if Str_isEmpty(m.titleLabel.text) then m.titleLabel.text = Str_orEmpty(w.title)
    m.isEpisode = LCase(Str_orEmpty(w.type)) = "episode" and not m.isExtra
    m.seriesTitle = Str_orEmpty(w.series_title)
    if m.isEpisode then
        ' "S2·E8", or a sports game's air date: /watch carries episode_labels and air_date (Silo
        ' Android #1035); the Info pane's Episode row reads this tag too.
        tag = EpLabel_of(w, "dotted")
        if m.seriesTitle <> "" then
            m.titleLabel.text = m.seriesTitle
            m.epTag.text = Str_joinDots([tag, w.title])
        else
            m.epTag.text = tag
        end if
    else
        m.epTag.text = ""
    end if
    m.epTag.visible = m.epTag.text <> ""

    ' Choose the file: explicit param, the user's last file, else what a detail page's Auto shows with
    ' nothing picked (Edition.brs: the last-played edition, else the first in server order, and in it
    ' the first file in server order the quality preference allows; Silo Android ecd342310 / #1133
    ' selectPlaybackVersion), else the first version.
    versions = Arr_or(w.versions)
    fileId = Str_orEmpty(p.fileId)
    fileSource = "param"
    if fileId = "" and w.user_data <> invalid then
        fileId = Str_orEmpty(w.user_data.last_file_id)
        fileSource = "last_file"
    end if
    if fileId <> "" then
        ok = false
        for each v in versions
            if Str_orEmpty(v.file_id) = fileId then ok = true
        end for
        ' An extra's watch detail may list no versions; the caller's file id is then the file.
        if versions.Count() = 0 and m.isExtra and fileId = Str_orEmpty(p.fileId) then ok = true
        if not ok then fileId = ""
    end if
    if fileId = "" then
        quality = Settings_quality()
        st = Edition_resolve(w, "", invalid, quality)
        if st.version <> invalid then
            fileId = Str_orEmpty(st.version.file_id)
            fileSource = "auto edition=" + st.source + " quality=" + quality
        end if
    end if
    if fileId = "" and versions.Count() > 0 then
        fileId = Str_orEmpty(versions[0].file_id)
        fileSource = "first"
    end if
    if fileId = "" then
        ' One fresh read of the item first (docs/playback-errors.md, 1001).
        if Recovery_rereadInventory() then return
        PlaybackError_show("1001")
        return
    end if
    if fileSource <> "param" then Diag_log("[siku-playback] start file=" + fileId + " source=" + fileSource)
    m.fileId = fileId
    m.version = invalid
    for each v in versions
        if Str_orEmpty(v.file_id) = fileId then m.version = v
    end for
    collectMarkers()
    m.markersFileId = fileId
    if m.version <> invalid then m.chapters = Arr_or(m.version.chapters)
    m.scrubber.markers = m.markers
    m.scrubber.chapters = m.chapters
    if m.version <> invalid then m.duration = Content_num(m.version.duration_seconds)
    if m.duration <= 0 and w.user_data <> invalid then m.duration = Content_num(w.user_data.duration_seconds)
    if m.duration <= 0 then m.duration = Num_or(p.durationSeconds, 0)
    m.scrubber.duration = m.duration

    if m.isExtra then
        ' Extras chain to nothing (Android TV passes them as source "extra" from position 0).
    else if m.shuffle <> invalid then
        ' A shuffle replaces the series order: the server names what plays next.
        resolveShuffleNext()
    else if m.isEpisode then
        resolveNextEpisode()
        loadOnDeck()
    end if
    ensureFreshToken()
end sub

' Markers in {kind, start, end} form for the file that plays (Silo Android #527): the version's
' marker_segments, else its own intro / recap / credits / preview ranges. The title-level ranges
' belong to the default version, so they are used only when the server reports no per-version
' markers at all (an older server).
sub collectMarkers()
    m.markers = markersOf(m.version, m.watch)
    if m.skipOffer <> invalid then SkipOffer_setMarkers(m.skipOffer, m.markers)
    logCreditsRanges()
end sub

' "[siku-playback] credits ranges=2 closing_at=2650" when the file has credits (Silo Android #694 / #994).
' Also "[siku-playback] marker bands intro=1 recap=0 credits=2 preview=0" when the scrubber draws any
' (Silo Android #934: one band per range, in the shared palette).
sub logCreditsRanges()
    counts = { intro: 0, recap: 0, credits: 0, preview: 0 }
    total = 0
    for each kind in ["intro", "recap", "credits", "preview"]
        counts[kind] = Markers_ranges(m.markers, kind).Count()
        total = total + counts[kind]
    end for
    if total > 0 then Diag_log("[siku-playback] marker bands intro=" + counts.intro.ToStr() + " recap=" + counts.recap.ToStr() + " credits=" + counts.credits.ToStr() + " preview=" + counts.preview.ToStr())
    n = counts.credits
    if n = 0 then return
    Diag_log("[siku-playback] credits ranges=" + n.ToStr() + " closing_at=" + Int(Markers_finalCreditsStart(m.markers)).ToStr())
end sub

function markersOf(version as dynamic, w as dynamic) as object
    out = []
    segs = []
    if version <> invalid then segs = Arr_or(version.marker_segments)
    if segs.Count() > 0 then
        for each sg in segs
            if sg <> invalid and sg.start_seconds <> invalid and sg.end_seconds <> invalid then
                out.Push({ kind: LCase(Str_orEmpty(sg.kind)), start: Content_num(sg.start_seconds), "end": Content_num(sg.end_seconds) })
            end if
        end for
        return out
    end if
    perVersion = false
    if version <> invalid then
        for each kind in ["intro", "recap", "credits", "preview"]
            if version.DoesExist(kind) then perVersion = true
        end for
    end if
    for each kind in ["intro", "recap", "credits", "preview"]
        mk = invalid
        if perVersion then
            mk = version[kind]
        else if w <> invalid then
            mk = w[kind]
        end if
        if mk <> invalid and Type(mk) = "roAssociativeArray" then
            s0 = mk.start_seconds
            e0 = mk.end_seconds
            if s0 = invalid then s0 = mk.start
            if e0 = invalid then e0 = mk["end"]
            if s0 <> invalid and e0 <> invalid then out.Push({ kind: kind, start: Content_num(s0), "end": Content_num(e0) })
        end if
    end for
    return out
end function

' Adopts the marker ranges of one file and redraws the scrubber's bands. A Skip pill shown for a
' range that no longer exists goes away at the next position tick (checkMarkers).
sub applyMarkers(markers as object)
    m.markerTicket = m.markerTicket + 1   ' a reconcile read sent before this is stale now
    m.markers = markers
    m.scrubber.markers = m.markers
    if m.skipOffer <> invalid then
        SkipOffer_setMarkers(m.skipOffer, m.markers)
        skipSync()
    end if
    logCreditsRanges()
end sub

' The file the plan plays (a replan or recovery can land on another version of the title).
function planFileId(plan as dynamic) as string
    f = ""
    if plan <> invalid then f = Str_orEmpty(plan.effective_media_file_id)
    if f = "" then f = m.fileId
    return f
end function

' Reads the playing file's markers again, naming the file so the server fills that version's
' on-demand markers (TvPlayerViewModel.reconcileMarkers, Silo Android #527). Android does this after
' every control connection; Siku has no control socket, so it reads after every session start and
' after a replan that lands on another file. A late answer never replaces newer ranges.
sub reconcileMarkers()
    if m.sessionId = "" or m.itemId = "" or m.markersFileId = "" then return
    m.markerTicket = m.markerTicket + 1
    ctx = { ticket: m.markerTicket, sessionId: m.sessionId, fileId: m.markersFileId, itemId: m.itemId }
    Api_get("/api/v2/watch/" + Str_urlEncode(m.itemId), { image_size: "medium", file_id: m.markersFileId }, "onMarkersReconciled", ctx)
end sub

sub onMarkersReconciled(event as object)
    resp = Api_result(event)
    if m.closing or resp.context = invalid then return
    c = resp.context
    if c.ticket <> m.markerTicket or c.sessionId <> m.sessionId or c.fileId <> m.markersFileId or c.itemId <> m.itemId then return
    if not resp.ok or resp.data = invalid or Type(resp.data) <> "roAssociativeArray" then return
    version = invalid
    for each v in Arr_or(resp.data.versions)
        if v <> invalid and Str_orEmpty(v.file_id) = c.fileId then version = v
    end for
    if version = invalid then return
    applyMarkers(markersOf(version, resp.data))
    Diag_log("[siku-playback] markers file=" + c.fileId + " count=" + m.markers.Count().ToStr())
end sub

' A replan that lands on another file takes that file's markers from the watch detail, then
' reads them again (TvPlayerViewModel.adoptFileMarkersAfterReplan).
sub adoptFileMarkers(fileId as string)
    m.markersFileId = fileId
    version = invalid
    if m.watch <> invalid then
        for each v in Arr_or(m.watch.versions)
            if v <> invalid and Str_orEmpty(v.file_id) = fileId then version = v
        end for
    end if
    applyMarkers(markersOf(version, m.watch))
    reconcileMarkers()
end sub

' Refresh the token first when it would run out during the title: the Video node can't change its
' headers mid-stream (a media 401/403 later is handled by Recovery_authRefresh).
sub ensureFreshToken()
    s = m.global.session
    expiresAt = Num_or(s.expiresAt, 0)
    if not Str_isEmpty(s.refreshToken) and expiresAt > 0 and expiresAt - Time_nowSeconds() < playbackTokenMargin() then
        if startTokenRefresh("start") then return
    end if
    fetchCapabilities()
end sub

' Seconds the access token must still last at the start: the rest of the title plus 10 minutes
' (pauses, buffering), or 5 minutes when the length is unknown.
function playbackTokenMargin() as integer
    if m.duration <= 0 then return 300
    startAt = 0.0
    p = m.top.params
    if p <> invalid and p.startPosition <> invalid then
        startAt = Num_or(p.startPosition, 0)
    else if m.watch <> invalid and Type(m.watch.user_data) = "roAssociativeArray" then
        startAt = Content_num(m.watch.user_data.position_seconds)
    end if
    remaining = m.duration - startAt
    if remaining < 0 then remaining = 0
    return Int(remaining) + 600
end function

' Asks the shared AuthTask for a new access token; onTokenRefreshed goes on with `action`
' ("start": the playback start, "media": the reconnect after the media refused the token).
' The observer is scoped to this screen, so another screen's observer on the task is kept.
function startTokenRefresh(action as string) as boolean
    s = m.global.session
    auth = m.global.authTask
    if auth = invalid or Str_isEmpty(s.refreshToken) then return false
    m.tokenAction = action
    m.waitingForToken = true
    auth.observeFieldScoped("generation", "onTokenRefreshed")
    m.refreshTimeout.control = "stop"
    m.refreshTimeout.control = "start"
    auth.refreshRequest = { token: s.accessToken }
    return true
end function

sub onTokenRefreshed()
    if m.waitingForToken <> true then return
    m.waitingForToken = false
    m.refreshTimeout.control = "stop"
    auth = m.global.authTask
    if auth <> invalid then auth.unobserveFieldScoped("generation")
    if m.closing then return
    if m.tokenAction = "media" then
        Recovery_authReconnect()
        return
    end if
    fetchCapabilities()
end sub

function cachedCaps() as dynamic
    if not m.global.hasField("playbackCaps") then return invalid
    c = m.global.playbackCaps
    if c = invalid or Str_isEmpty(c.installation_id) then return invalid
    return c
end function

sub fetchCapabilities()
    c = cachedCaps()
    if c <> invalid then
        startSession(c.installation_id)
        return
    end if
    Api_get("/api/v2/playback/capabilities", invalid, "onCapabilities")
end sub

sub onCapabilities(event as object)
    resp = Api_result(event)
    if m.closing then return
    if not resp.ok or resp.data = invalid then
        PlaybackError_show("2001", { detail: Api_errorText(resp) })
        return
    end if
    caps = resp.data
    hasV3 = false
    for each v in Arr_or(caps.protocol_versions)
        if Content_num(v) = 3 then hasV3 = true
    end for
    hasSeq = false
    for each f in Arr_or(caps.features)
        if f = "sequenced_progress_v1" then hasSeq = true
    end for
    if caps.state <> "available" or caps.allowed <> true or not hasV3 or not hasSeq or Str_isEmpty(caps.installation_id) then
        number = "2001"
        if not hasV3 or not hasSeq then number = "2007"
        PlaybackError_show(number, { detail: Tx("Playback isn't available on this server.") })
        return
    end if
    ' deliveries: PlaybackCaps offers the MPEG-TS copy only to a server listing server_remux_hls.
    entry = { installation_id: caps.installation_id, features: Arr_or(caps.features), deliveries: Arr_or(caps.deliveries), fetchedAt: Time_nowSeconds() }
    if m.global.hasField("playbackCaps") then
        m.global.playbackCaps = entry
    else
        m.global.addFields({ playbackCaps: entry })
    end if
    startSession(caps.installation_id)
end sub

function installationId() as string
    c = cachedCaps()
    if c = invalid then return ""
    return c.installation_id
end function

sub startSession(installation as string)
    if m.renew <> invalid then
        ' A renewal (renewSession): the position and tracks playing now, no Rewind on Resume.
        body = PlaybackCaps_startBody(installation, m.fileId, m.attemptId, m.renew.at, m.renew.audioId, m.renew.subtitleTrackId)
        Bufq_decorateBody(body, invalid)
        m.lastRequestBody = body
        Api_send("POST", "/api/v2/playback/start", body, "onStart", { attemptId: m.attemptId, renewAt: m.renew.at })
        return
    end if
    p = m.top.params
    startPos = invalid
    if p.startPosition <> invalid then
        spv = p.startPosition
        if (Type(spv) = "roInt" or Type(spv) = "Integer" or Type(spv) = "roFloat" or Type(spv) = "Float" or Type(spv) = "Double" or Type(spv) = "roDouble") and spv >= 0 then startPos = spv * 1.0
    end if
    ' Rewind on Resume (Settings → Playback → Episodes): back up a few seconds when continuing a
    ' partly watched title. Only when the caller passed the resume position; a server-side resume
    ' (no start_position) cannot be adjusted here.
    if startPos <> invalid and startPos > 0 and not PlaybackCaps_truthy(p.skipResumeRewind) then
        rewind = Settings_resumeRewindSeconds()
        if rewind > 0 then
            startPos = startPos - rewind
            if startPos < 0 then startPos = 0
        end if
    end if
    ' Track choices from the detail page, as ids ("file:<id>:audio:<n>" / "file:<id>:subtitle:<n>").
    ' Indexes are turned into ids for the file that actually plays; ids for another file are dropped,
    ' Off (-1) and Auto send nothing so the profile preference applies. Never send -1.
    audioId = Str_orEmpty(p.audioTrackId)
    if audioId = "" and p.audioTrackIndex <> invalid and p.audioTrackIndex >= 0 then audioId = Tracks_audioId(m.fileId, Int(p.audioTrackIndex))
    subId = Str_orEmpty(p.subtitleTrackId)
    if subId = "" and p.subtitleTrackIndex <> invalid and p.subtitleTrackIndex >= 0 then subId = Tracks_subtitleId(m.fileId, Int(p.subtitleTrackIndex))
    prefix = "file:" + m.fileId + ":"
    if audioId <> "" and Left(audioId, Len(prefix)) <> prefix then audioId = ""
    if subId <> "" and Left(subId, Len(prefix)) <> prefix then subId = ""
    ' A track the server has no way to show (Silo Android #776) never goes into the start request:
    ' the server would refuse it with subtitle_codec_unsupported and playback would end.
    if subId <> "" and unplayableCatalogSubtitle(subId) then
        Diag_log("[siku-playback] subtitle request dropped: " + subId + " has no format the server can show")
        subId = ""
    end if
    m.explicitSubtitleId = subId
    body = PlaybackCaps_startBody(installation, m.fileId, m.attemptId, startPos, audioId, subId)
    Bufq_decorateBody(body, invalid)
    m.lastRequestBody = body
    Api_send("POST", "/api/v2/playback/start", body, "onStart", { attemptId: m.attemptId })
end sub

'  A start answer that will never be played (onStart: the player closed, or the answer belongs to an
' earlier attempt) may still have opened a server session: stop it through MainScene's durable
' stop job (it outlives this screen). The position keeps Continue Watching where it was: a
' renewal's (the live position when the player is closing on it, else where it renewed), else
' where the server anchored the plan, else the start position asked for. Nothing is sent when
' the answer carries no session.
sub stopUnusedSession(resp as object, reason as string)
    if resp = invalid or not resp.ok or Type(resp.data) <> "roAssociativeArray" then return
    d = resp.data
    sid = Str_orEmpty(d.session_id)
    plan = d.playback_plan
    if sid = "" and Type(plan) = "roAssociativeArray" then sid = Str_orEmpty(plan.session_id)
    if sid = "" then return
    inst = installationId()
    if inst = "" then return
    ctx = resp.context
    position = invalid
    sameAttempt = ctx <> invalid and Str_orEmpty(ctx.attemptId) = m.attemptId
    if ctx <> invalid and ctx.renewAt <> invalid then
        position = Num_or(ctx.renewAt, 0)
        ' Closing on the renewal itself: the stream played on while it was asked for.
        if reason = "closing" and sameAttempt and m.position > position then position = m.position
    else if Type(plan) = "roAssociativeArray" and Type(plan.timeline) = "roAssociativeArray" then
        tl = plan.timeline
        position = Num_or(tl.timeline_offset_seconds, 0) + Num_or(tl.player_start_seconds, 0)
    end if
    if position = invalid and sameAttempt and m.lastRequestBody <> invalid and m.lastRequestBody.start_position <> invalid then position = Num_or(m.lastRequestBody.start_position, 0)
    body = { installation_id: inst, stop_id: m.di.GetRandomUUID(), sequence: 1, is_paused: true }
    if position <> invalid then body.position = position
    posText = "-"
    if position <> invalid then posText = Int(position).ToStr()
    Diag_log("[siku-playback] unused session stopped reason=" + reason + " position=" + posText)
    job = { sid: sid, body: body, baseUrl: Str_orEmpty(m.global.session.serverUrl), identity: PlaybackJobs_identity(m.global.session), player: invalid }
    scene = m.top.getScene()
    if scene <> invalid and PlaybackCaps_truthy(scene.callFunc("playbackStop", job)) then return
    ' onStopped ignores it: its sid is not this close's.
    Api_send("DELETE", "/api/v2/playback/" + Str_urlEncode(sid), body, "onStopped", { sid: sid })
end sub

' Whether the subtitle id ("file:<id>:subtitle:<combined index>") names a catalog track of the
' playing version that the server cannot show (Tracks_subtitleUnplayable).
function unplayableCatalogSubtitle(subId as string) as boolean
    if m.version = invalid then return false
    marker = ":subtitle:"
    at = Instr(1, subId, marker)
    if at = 0 then return false
    combined = Int(Val(Mid(subId, at + Len(marker))))
    tracks = Arr_or(m.version.subtitle_tracks)
    o = Tracks_subtitleOrdinal(tracks, combined)
    if o < 0 then return false
    return Tracks_subtitleUnplayable(tracks[o])
end function

sub onStart(event as object)
    resp = Api_result(event)
    if m.closing then
        ' Back (or a covering screen) while the start was on its way: the server opened a session
        ' nobody will play or stop. Close it, or it counts against stream limits until it expires.
        stopUnusedSession(resp, "closing")
        return
    end if
    ' An answer for an earlier attempt (Up Next moved on, or a 409 restarted the attempt) never
    ' mounts on this one.
    if resp.context = invalid or Str_orEmpty(resp.context.attemptId) <> m.attemptId then
        Diag_log("[siku-playback] start answer dropped: it belongs to an earlier attempt")
        stopUnusedSession(resp, "stale")
        return
    end if
    if resp.status = 409 and not m.retriedInstall then
        ' installation_changed: refetch capabilities once and start a fresh attempt.
        m.retriedInstall = true
        m.attemptId = m.di.GetRandomUUID()
        if m.global.hasField("playbackCaps") then m.global.playbackCaps = {}
        fetchCapabilities()
        return
    end if
    if m.renew <> invalid and resp.status <> 409 and not (resp.ok and Type(resp.data) = "roAssociativeArray" and Str_orEmpty(resp.data.outcome) = "playable") then
        ' A renewal the server refused or never answered: the stream keeps playing; only the
        ' position stops being recorded (as before renewals existed).
        Diag_log("[siku-playback] session renewal failed status=" + Str_orEmpty(resp.status) + "; playing on without a session")
        stopped = m.renew.stopped
        m.renew = invalid
        if stopped then
            ' Renewed from a reconnect: nothing is playing any more.
            PlaybackError_show("3004", { reason: "network_error" })
            return
        end if
        if Str_orEmpty(m.video.state) = "playing" or Str_orEmpty(m.video.state) = "paused" then setBuffering(false)
        return
    end if
    if resp.status = 426 then
        PlaybackError_show("2007", { detail: Tx("This server needs an update before it can stream to Roku.") })
        return
    end if
    if not resp.ok or resp.data = invalid then
        code = ""
        if resp.error <> invalid then code = Str_orEmpty(resp.error.code)
        PlaybackError_show(PlaybackError_serverNumber("", code), { detail: Api_errorText(resp) })
        return
    end if
    d = resp.data
    if d.outcome <> "playable" then
        msg = ""
        reason = ""
        if d.terminal <> invalid then
            msg = Str_orEmpty(d.terminal.message)
            reason = Str_orEmpty(d.terminal.reason)
        end if
        if msg = "" then msg = Tx("This title can't be played right now.")
        PlaybackError_show(PlaybackError_serverNumber(reason, ""), { detail: msg, reason: reason, decision: d })
        return
    end if
    problem = PlaybackCaps_planProblem(d)
    if problem <> "" then
        PlaybackError_show(PlaybackError_planProblemNumber(d), { detail: problem, decision: d })
        return
    end if
    m.sessionId = Str_orEmpty(d.session_id)
    if m.sessionId = "" then m.sessionId = Str_orEmpty(d.playback_plan.session_id)
    m.sequence = 0
    m.stopId = ""
    PlaybackCaps_notePlanFeatures(d)
    Bufq_noteDecision(d)
    ' One line per start for the debug console (telnet 8085): declared caps, request, decision.
    print PlaybackCaps_diagLine(m.lastRequestBody, d.playback_plan)
    renew = m.renew
    m.renew = invalid
    if renew <> invalid then
        ' The new session continues where the lost one was, with the viewer's subtitle and pause.
        Diag_log("[siku-playback] session renewed at " + Int(renew.at).ToStr() + " s")
        m.video.control = "stop"
        applyPlan(d.playback_plan, { mountKind: "start", resumeAt: renew.at, subtitleTrackId: renew.subtitleTrackId })
        if renew.paused then m.pauseAfterStart = true
    else
        applyPlan(d.playback_plan, { mountKind: "start" })
    end if
    ' Seek-bar previews follow the streamed file.
    Trickplay_bind(m.itemId, planFileId(d.playback_plan))
    ' Simulator aid (deep link debugHoldSeek=1): the simulator cannot hold a key, so a Right press
    ' that is never released starts a hold-seek session as a held key would.
    if m.top.params <> invalid and PlaybackCaps_truthy(m.top.params.debugHoldSeek) and not m.hsDebugDone then
        m.hsDebugDone = true
        Diag_log("[siku-trickplay] debugHoldSeek: holding Right")
        HoldSeek_press(1)
    end if
    ' Simulator aid (deep link debugVoice=<command>[:<seconds>]): a voice transport event, once.
    Voice_debugArm()
    ' Simulator aid (deep link debugDeepLink=<seconds>): a content deep link arrives mid-playback, once.
    DeepLink_debugArm()
    ' Simulator aid (deep link debugSkipPill=1): playback "plays" inside the first skip range, once.
    Skip_debugArm()
    ' Every new session reads the playing file's markers again (the start may also have landed on
    ' another version than the one asked for).
    if planFileId(d.playback_plan) <> m.markersFileId then
        adoptFileMarkers(planFileId(d.playback_plan))
    else
        reconcileMarkers()
    end if
    maybeRecoverSilentRemux(d.playback_plan)
    warnForcedDolby(d.playback_plan)
end sub

' The plan carries a Dolby track only because Force Dolby Audio Passthrough vouched for it: say so
' once, so silence is understood as the TV refusing the bitstream rather than a Siku fault.
sub warnForcedDolby(plan as object)
    if m.forcedDolbyWarned or plan = invalid or plan.effective_recipe = invalid then return
    p = PlaybackCaps_probe()
    codec = LCase(Str_orEmpty(plan.effective_recipe.audio_codec))
    if p.forcedAudio = invalid or not PlaybackCaps_has(p.forcedAudio, codec) then return
    m.forcedDolbyWarned = true
    m.global.toast = Tx("Dolby audio is sent as-is because Force Dolby Audio Passthrough is on. Your TV reports no Dolby support: if there is no sound, turn that setting off.")
end sub

' Roku's HLS player ignores audio muxed into fMP4 segments, and Silo's HLS remux (server_remux_hls)
' is exactly that, so such a plan plays silent on device. The video is started anyway (no black
' screen), and the server is asked once for another route as a failure recovery; it skips the
' attempted plan and usually answers with an H.264 MPEG-TS transcode, which has sound. A second
' remux_hls answer means nothing better exists on this server: say so.
sub maybeRecoverSilentRemux(plan as object)
    if plan = invalid or LCase(Str_orEmpty(plan.delivery)) <> "server_remux_hls" then return
    ' The MPEG-TS copy (hls_copy_mpegts_v1) is the packaging Roku plays audio from: keep it.
    if PlaybackCaps_isTsRemux(plan) then return
    if m.remuxRecoveryTried then
        m.global.toast = Tx("No sound expected: this file needs Silo's HLS remux, whose format Roku can't play audio from yet")
        return
    end if
    m.remuxRecoveryTried = true
    Diag_log("[siku-playback] server_remux_hls is fMP4 with muxed audio, which Roku plays silent; asking for another route")
    failure = { classification: "unsupported_container", message: "Roku cannot play audio muxed into fMP4 HLS segments" }
    sendReplan("failure_recovery", "recovery", failure)
end sub

' Hands a plan to the Video node (also used after a replan, and to remount the same plan).
' opts: { resumeAt: source seconds to continue from, subtitleTrackId: the track to select ("" = off) }.
sub applyPlan(plan as object, opts = invalid as dynamic)
    if opts = invalid then opts = {}
    Recovery_notePlan(plan)
    m.plan = plan
    ' No captions carry over from the previous plan (another episode's track): a plan with no
    ' subtitle pick shows none. A remount re-selects its track once it plays (onVideoState).
    m.video.subtitleTrack = ""
    m.video.globalCaptionMode = "Off"
    m.pauseAfterStart = false
    m.plannedAudioApplied = false
    resetBuffered()
    s = m.global.session
    stream = plan.stream
    tl = plan.timeline
    if tl = invalid then tl = {}
    m.timelineOffset = Content_num(tl.timeline_offset_seconds)
    m.planDuration = 0.0 ' the file's own duration, for the early-end check (Recovery_endedEarly)
    if plan.source <> invalid and Content_num(plan.source.duration_seconds) > 0 then
        m.duration = Content_num(plan.source.duration_seconds)
        m.planDuration = m.duration
        m.scrubber.duration = m.duration
    end if

    content = CreateObject("roSGNode", "ContentNode")
    url = Url_resolve(stream.url)
    content.Url = url
    content.Title = m.titleLabel.text
    fmt = "mp4"
    proto = LCase(Str_orEmpty(stream.protocol))
    container = LCase(Str_orEmpty(stream.container))
    if proto = "hls" or Instr(1, LCase(url), ".m3u8") > 0 then
        fmt = "hls"
    else if container = "mkv" or container = "matroska" then
        fmt = "mkv"
    else if container = "mp4" or container = "m4v" or container = "mov" then
        fmt = "mp4"
    else if container <> "" then
        fmt = container
    end if
    content.StreamFormat = fmt
    ' The account token goes only to the user's own server: a proxy node's URL (or any other
    ' origin) is signed and authorises itself, and a Video node sends HttpHeaders to every origin
    ' a playlist or redirect names (silo-roku hardware evidence H1, decision D-1).
    headers = []
    m.mountToken = ""   ' the account token baked into this mount's headers ("" = none sent)
    if Url_sameOrigin(url, Str_orEmpty(s.serverOrigin)) then
        headers.Push("Authorization: Bearer " + s.accessToken)
        m.mountToken = Str_orEmpty(s.accessToken)
    else
        Diag_log("[siku-playback] stream on another origin (" + Url_host(url) + "): no account headers")
    end if
    if stream.headers <> invalid then
        for each k in stream.headers
            headers.Push(k + ": " + Str_orEmpty(stream.headers[k]))
        end for
    end if
    content.HttpHeaders = headers
    ' StreamTestScreen replays the last stream Siku played, with its auth headers.
    if not m.global.hasField("lastStream") then m.global.addFields({ lastStream: {} })
    m.global.lastStream = { url: url, format: fmt, headers: headers, label: Str_orEmpty(plan.delivery) + " " + fmt }
    if LCase(Left(url, 5)) = "https" then content.HttpCertificatesFile = "common:/certs/ca-bundle.crt"
    if m.duration > 0 then content.Length = Int(m.duration)
    m.resumeAfterStart = invalid
    m.startSeek = invalid
    ' A lead-in reanchor's load starts at its target, 10 s or more into the stream (PlayerSeekReanchor).
    m.startLeadIn = PlaybackCaps_truthy(opts.leadIn)
    if opts.resumeAt <> invalid then
        ' Continue where we were (a replan or a subtitle remount); the server may already have
        ' anchored player_start_seconds there, and onVideoState seeks if it didn't.
        startAt = opts.resumeAt - m.timelineOffset
        ' A float's 9.99998 must not truncate a lead-in's PlayStart below the 10 s Roku honours.
        if m.startLeadIn then startAt = startAt + 0.01
        if startAt > 0 then content.PlayStart = Int(startAt)
        m.resumeAfterStart = opts.resumeAt
    else if Content_num(tl.player_start_seconds) > 0 then
        content.PlayStart = Int(Content_num(tl.player_start_seconds))
    end if
    ' Roku can open a copy remux's growing playlist seconds past its start: the first "playing"
    ' checks where it opened (SeekReanchor_checkStart).
    if opts.resumeAt = invalid and SeekReanchor_isCopyRemux(plan) then m.resumeAfterStart = m.timelineOffset + Content_num(tl.player_start_seconds)
    ' Until the Video node reports a position, the plan's start is where playback is: a replan,
    ' progress post or stop sent during the first buffer (the silent-remux recovery runs right after
    ' the start) must not report 0:00 for a resumed title.
    m.mountPlayed = false
    if opts.resumeAt <> invalid then
        m.position = Num_or(opts.resumeAt, 0) * 1.0
    else
        startSrc = Content_num(tl.source_start_seconds)
        if startSrc <= 0 then startSrc = m.timelineOffset + Content_num(tl.player_start_seconds)
        m.position = startSrc * 1.0
    end if
    if not m.scrubbing then m.scrubber.position = m.position

    ' Subtitles: only WebVTT/SRT sidecars can be rendered by the Video node (Subs_buildTrack adds
    ' the `token=` fallback and the timestamp_offset for the timeline offset and the viewer's delay).
    m.subtitleTracks = []
    m.subtitleIndex = -1
    m.renditionWanted = false
    m.renditionTimerArmed = false
    m.renditionTimer.control = "stop"
    tracks = []
    subInv = []
    if plan.subtitle <> invalid then subInv = Arr_or(plan.subtitle.inventory)
    m.subs.subtitleInventory = subInv
    ' A transcode may carry the selected embedded track as a WebVTT rendition of its own HLS stream
    ' (hls_subtitle_renditions_v1, Silo Android #611). That row is not mounted as a sidecar (its URL
    ' is a slow whole-file extraction); it is selected on the Video node instead. A rendition in a
    ' shape the client must refuse is ignored, so the row stays an ordinary sidecar.
    ' Under hls_subtitle_renditions_all_v1 every embedded text row of an HLS plan is a rendition of
    ' the stream (its own hls_rendition), and on an MKV original each row the server marks
    ' native_selectable (and the plan's own native embedded subtitle) is the file's own track Roku
    ' draws (Silo Android #770): all are switched on the playing content, none is downloaded.
    ' A row the server cannot show (`unplayable`, Silo Android #776) is never offered.
    rendition = PlaybackCaps_hlsRendition(plan)
    if rendition <> invalid and rendition.problem = true then rendition = invalid
    planNative = ""
    if not m.nativeSubsOff then planNative = PlaybackCaps_nativeSubtitleName(plan)
    planSubTrackId = ""
    if plan.subtitle <> invalid then planSubTrackId = Str_orEmpty(plan.subtitle.track_id)
    counts = { sidecars: 0, renditions: 0, native: 0, unavailable: 0 }
    ' An index loop: the helpers below walk the same inventory array, and nested for each loops over
    ' one array share its iterator in brs-engine (the outer loop ended after one row).
    for si = 0 to subInv.Count() - 1
        t = subInv[si]
        track = invalid
        rowRend = invalid
        if not m.renditionSidecars then rowRend = PlaybackCaps_rowRendition(plan, t)
        nativeName = ""
        if not m.nativeSubsOff then
            if planNative <> "" and Str_orEmpty(t.track_id) = planSubTrackId then nativeName = planNative else nativeName = PlaybackCaps_nativeRowName(plan, t)
        end if
        if Tracks_subtitleUnplayable(t) then
            counts.unavailable = counts.unavailable + 1
        else if rowRend <> invalid then
            track = Subs_renditionTrack(t, rowRend)
            track.allRend = true
            m.subtitleTracks.Push(track)
            counts.renditions = counts.renditions + 1
        else if rendition <> invalid and Str_orEmpty(t.track_id) = rendition.trackId then
            track = Subs_renditionTrack(t, rendition)
            m.subtitleTracks.Push(track)
            counts.renditions = counts.renditions + 1
        else if nativeName <> "" then
            track = Subs_nativeTrack(t, nativeName)
            m.subtitleTracks.Push(track)
            counts.native = counts.native + 1
        else
            track = Subs_buildTrack(t)
            if track <> invalid then
                m.subtitleTracks.Push(track)
                tracks.Push({ Language: track.language, TrackName: track.url, Description: track.label })
                counts.sidecars = counts.sidecars + 1
            else
                counts.unavailable = counts.unavailable + 1
            end if
        end if
    end for
    if tracks.Count() > 0 then content.SubtitleTracks = tracks

    ' Default subtitle: the caller's choice (a remount keeps the current track), else the detail
    ' page's pick (the plan carries it), else the profile's language and Off/Auto/Always choice as
    ' Android TV resolves it (Subs_autoChoice), else whatever the plan selected, if we can render it.
    m.pendingSubtitleTrackId = ""
    planSubId = ""
    if plan.subtitle <> invalid and Str_orEmpty(plan.subtitle.mode) <> "off" and plan.selected_tracks <> invalid and plan.selected_tracks.subtitle <> invalid then
        planSubId = Str_orEmpty(plan.selected_tracks.subtitle.id)
    end if
    if opts.subtitleFrom <> invalid then
        ' A replan moved to another version of the title (Silo Android #684): keep the subtitle
        ' when this file has it (the server's selection, else the same track by identity). When it
        ' has none, the plan plays with subtitles Off, and that Off is not the viewer's choice: the
        ' carried pick is dropped, so the next episode starts from Auto (the series choice).
        keep = ""
        if planSubId <> "" then
            for each st in m.subtitleTracks
                if st.trackId = planSubId then keep = planSubId
            end for
        end if
        if keep = "" then
            eq = Subs_equivalentIndex(opts.subtitleFrom)
            if eq >= 0 then keep = m.subtitleTracks[eq].trackId
        end if
        m.pendingSubtitleTrackId = keep
        if keep = "" then
            m.carriedSubtitle = invalid
            Diag_log("[siku-playback] subtitle off: file " + planFileId(plan) + " has no " + Str_orEmpty(opts.subtitleFrom.language) + " track like the one playing")
        end if
    else if opts.subtitleTrackId <> invalid then
        m.pendingSubtitleTrackId = Str_orEmpty(opts.subtitleTrackId)
    else if m.forceSubtitlesOff then
        ' The detail page chose "Off · Start without subtitles".
    else if Str_orEmpty(m.explicitSubtitleId) <> "" then
        m.pendingSubtitleTrackId = planSubId
        if m.pendingSubtitleTrackId = "" then m.pendingSubtitleTrackId = m.explicitSubtitleId
    else if m.carriedSubtitle <> invalid and m.carriedSubtitle.off = true then
        ' The viewer turned subtitles off earlier in this series.
    else
        autoPick = Subs_autoChoice(planAudioLanguage(plan))
        if autoPick >= 0 then
            m.pendingSubtitleTrackId = m.subtitleTracks[autoPick].trackId
            picked = m.subtitleTracks[autoPick]
            Diag_log("[siku-playback] subtitle auto: " + picked.trackId + " source=" + picked.source + " codec=" + picked.codec + " of " + m.subtitleTracks.Count().ToStr() + " renderable")
        else if autoPick = -2 then
            m.pendingSubtitleTrackId = planSubId
        end if
    end if

    ' The mount opens on its pick by the name Roku lists it under (an MKV's own track, an every-track
    ' rendition by Roku's DEFAULT-first number), and draws nothing until the first check when it
    ' cannot (a sidecar beside the stream's own renditions, which Roku showed by the caption
    ' language until then).
    pendingTrack = invalid
    for each st in m.subtitleTracks
        if m.pendingSubtitleTrackId <> "" and st.trackId = m.pendingSubtitleTrackId then pendingTrack = st
    end for
    streamRenditions = rendition <> invalid or counts.renditions > 0
    preselect = Subs_preselectName(pendingTrack, PlaybackCaps_defaultRenditionIndex(plan))
    if preselect <> "" then content.SubtitleConfig = { TrackName: preselect }
    m.subsHold = Subs_holdsUntilChecked(pendingTrack, preselect, streamRenditions)
    if counts.renditions + counts.native + counts.unavailable > 0 or preselect <> "" then
        pickLog = "none"
        if pendingTrack <> invalid then pickLog = pendingTrack.trackId
        if preselect = "" then preselect = "none"
        Diag_log("[siku-playback] subtitle mount: sidecars=" + counts.sidecars.ToStr() + " renditions=" + counts.renditions.ToStr() + " native=" + counts.native.ToStr() + " unavailable=" + counts.unavailable.ToStr() + " pick=" + pickLog + " preselect=" + preselect + " hold=" + Str_orEmpty(m.subsHold))
    end if

    ' A sidecar the server may still be extracting (a first-time embedded track) is fetched once to
    ' learn when it is ready; the plan is remounted then (SubtitleSelect.brs).
    Subs_onMount()
    if m.pendingSubtitleTrackId <> "" then
        for each st in m.subtitleTracks
            if st.trackId = m.pendingSubtitleTrackId then Subs_probeIfNeeded(st)
        end for
    end if

    m.video.content = content
    m.video.control = "play"
    setBuffering(true)
    m.progressTimer.control = "start"
    ' Buffering quality: a new adoption, or a same-plan remount (a source reload only).
    mountKind = Str_orEmpty(opts.mountKind)
    if mountKind = "" then mountKind = "start"
    Bufq_onPlanMounted(plan, mountKind)
    updateHudQualityLabel()
    ' Follow the syncable subtitles of this file (their timing and running sync jobs).
    if not m.subs.syncLoaded then Subs_syncReload()
end sub

' Language of the audio track the plan plays (from this file's version), for automatic subtitles.
function planAudioLanguage(plan as object) as string
    if m.version = invalid then return ""
    tracks = Arr_or(m.version.audio_tracks)
    if tracks.Count() = 0 then return ""
    idx = -1
    if plan.selected_tracks <> invalid and plan.selected_tracks.audio <> invalid then
        a = plan.selected_tracks.audio
        if a.index <> invalid then idx = Int(Val(Str_orEmpty(a.index)))
    end if
    if idx < 0 or idx >= tracks.Count() then
        idx = 0
        for i = 0 to tracks.Count() - 1
            if tracks[i]["default"] = true then
                idx = i
                exit for
            end if
        end for
    end if
    return Str_orEmpty(tracks[idx].language)
end function

' Fetches the mounted sidecar again (a delay change or new server timing): the Video node keeps the
' cues it parsed, so the same plan is remounted at the current position with the same track.
sub remountSubtitles()
    if m.plan = invalid or m.closing then return
    keepId = Subs_selectedTrackId()
    resumeAt = m.position
    m.video.control = "stop"
    applyPlan(m.plan, { resumeAt: resumeAt, subtitleTrackId: keepId, mountKind: "remount" })
end sub

' ---------- Video events ----------

sub onVideoState()
    st = m.video.state
    Bufq_onVideoState(st)
    if m.skipOffer <> invalid then skipEvent({ type: "player", state: st })
    SeekReanchor_onStartSeekState(st)
    if st = "buffering" then
        setBuffering(true)
    else if st = "playing" then
        setBuffering(false)
        Recovery_notePlaying()
        Launch_ready("playing")
        m.mountPlayed = true
        applyPlannedAudioTrack()
        if not Recovery_reconnecting() then m.bufferLabel.text = Tx("Buffering")
        m.isPaused = false
        m.playPauseBtn.iconUri = "pkg:/images/icons/pause.png"
        pausing = m.pauseAfterStart
        if m.pauseAfterStart then
            ' A seek re-anchored while paused (PlayerSeekReanchor): the new plan stays paused there.
            m.pauseAfterStart = false
            m.video.control = "pause"
        end if
        ' Only when PlayStart didn't land us there already (a copy remux opened late reanchors).
        if m.resumeAfterStart <> invalid then SeekReanchor_checkStart(pausing)
        if m.pendingSubtitleTrackId <> "" then
            for i = 0 to m.subtitleTracks.Count() - 1
                if m.subtitleTracks[i].trackId = m.pendingSubtitleTrackId then setSubtitle(i)
            end for
            m.pendingSubtitleTrackId = ""
        end if
        Subs_onFirstPlaying()
        if m.renditionWanted then selectRendition()
    else if st = "paused" then
        m.isPaused = true
        m.playPauseBtn.iconUri = "pkg:/images/icons/play.png"
        sendProgress()
    else if st = "finished" then
        ' Roku also says "finished" right after an error, and for content a replan or reconnect is
        ' replacing: only the end of a plan that played closes the player or opens Up Next.
        refusal = Recovery_finishedRefusal()
        if refusal <> "" then
            Diag_log("[siku-playback] finished ignored reason=" + refusal)
            return
        end if
        if handleEarlyEnd() then return
        onFinished()
    else if st = "error" then
        ' A dropped connection reconnects; anything else gets a failure_recovery replan first, and
        ' the numbered error when nothing is left (PlaybackRecovery.brs).
        info = invalid
        if m.video.hasField("errorInfo") then info = m.video.errorInfo
        Recovery_onVideoError(m.video.errorCode, Str_orEmpty(m.video.errorMsg), Str_orEmpty(m.video.errorStr), info)
    end if
end sub

' bufferingStatus: { percentage, isUnderrun, prebufferDone } while the Video node buffers; it can
' be invalid or partial. The label is full-width and centered, so no measuring is needed.
sub onBufferingStatus()
    st = m.video.bufferingStatus
    text = Tx("Buffering")
    if Recovery_reconnecting() then text = Tx("Reconnecting")
    if st <> invalid and Type(st) = "roAssociativeArray" then
        pct = Int(Num_or(st.percentage, -1))
        if pct >= 0 and pct <= 100 then text = text + " " + pct.ToStr() + "%"
    end if
    m.bufferLabel.text = text
end sub

' downloadedSegment (HLS / DASH only): each event names the segment just fetched. Its start and
' duration are read loosely (the keys and units differ between Roku OS releases; values over
' 100000 are milliseconds) and the furthest end becomes the buffered position, in source time.
' Progressive MP4 never fires it, so the scrubber shows no buffered segment there.
sub onDownloadedSegment()
    seg = m.video.downloadedSegment
    if seg = invalid or Type(seg) <> "roAssociativeArray" then return
    Bufq_onSegment(seg)
    startS = Num_or(seg.segStartTime, -1)
    if startS < 0 then startS = Num_or(seg.startTime, -1)
    if startS < 0 then startS = Num_or(seg.start, -1)
    if startS < 0 then return
    durS = Num_or(seg.segDuration, 0)
    if durS <= 0 then durS = Num_or(seg.duration, 0)
    if startS > 100000 then startS = startS / 1000
    if durS > 100000 then durS = durS / 1000
    endS = startS + durS + m.timelineOffset
    if endS > m.bufferedEnd then
        m.bufferedEnd = endS
        if not m.scrubbing then m.scrubber.buffered = m.bufferedEnd
    end if
end sub

sub resetBuffered()
    m.bufferedEnd = -1.0
    m.scrubber.buffered = -1.0
end sub

sub onVideoDuration()
    if m.duration <= 0 and m.video.duration > 0 then
        m.duration = m.video.duration
        m.scrubber.duration = m.duration
    end if
end sub

sub onVideoPosition()
    ' A lead-in reanchor's hold: the stopped node's position is the old stream's.
    if m.plan = invalid or m.reanchorHolding then return
    SeekReanchor_checkStartSeek()
    ' Before the mount first plays, Roku reports 0 while it buffers towards PlayStart: the plan's
    ' start (applyPlan) stays the position until a real reading arrives.
    if not m.mountPlayed and Num_or(m.video.position, 0) < 1 and m.position > 1 then return
    prevPosition = m.position
    m.position = m.video.position + m.timelineOffset
    ' The scrubber is drawn only with the controls; showControls catches it up.
    if not m.scrubbing and m.controls.visible then m.scrubber.position = m.position
    AiLive_onPosition()
    checkMarkers()
    checkUpNext(prevPosition)
end sub

sub seekToSource(seconds as float)
    if seconds < 0 then seconds = 0
    if m.duration > 0 and seconds > m.duration - 1 then seconds = m.duration - 1
    ' Every seek reaches the skip pills at once (SkipOffer.brs; those it sends itself are noted there).
    if not m.skipApplying and m.skipOffer <> invalid then skipEvent({ type: "seek", seconds: seconds })
    ' A copy remux's open-ended window: the server re-anchors the stream there (PlayerSeekReanchor).
    if SeekReanchor_intercept(seconds) then return
    resetBuffered()
    Bufq_onSeek()
    m.video.seek = seconds - m.timelineOffset
    m.position = seconds
    m.scrubber.position = seconds
end sub

' A "finished" short of the file's end (Recovery_endedEarly): the first one at a point reconnects
' there (true: handled); a second one at the same point goes on as the end, marked m.endedEarly.
function handleEarlyEnd() as boolean
    if not Recovery_endedEarly(m.position, m.planDuration) then return false
    stopAt = Int(m.position).ToStr()
    dur = Int(m.planDuration).ToStr()
    if Recovery_earlyEndAction(m.position, m.earlyEndAt) = "resume" then
        m.earlyEndAt = m.position
        if Recovery_reconnect("early_end") then
            Diag_log("[siku-playback] ended early at " + stopAt + " s of " + dur + " s; resuming there")
            return true
        end if
    end if
    Diag_log("[siku-playback] ended early again at " + stopAt + " s of " + dur + " s; treating it as the end (not finished, no auto-play)")
    m.endedEarly = true
    return false
end function

sub onFinished()
    if m.finished then return
    m.finished = true
    ' An early end is not the end of the item: the series page does not move on from it (unless the
    ' credits were reached before), and nothing plays next by itself (the next item would meet the
    ' same failing source; silo-roku f5078a0).
    if m.endedEarly <> true then m.reachedCreditsOrEnd = true
    m.progressTimer.control = "stop"
    if m.upNextDismissed then
        exitPlayer()
        return
    end if
    ' Next episode Off (Silo Android #1270): an episode that ends closes the player cleanly, unless the
    ' viewer opened the card by hand; a shuffle keeps its own queue.
    if nextUpOff() and m.endedEarly <> true and not m.upNext.visible then
        Diag_log("[siku-playback] next episode off: the episode ended; closing the player without Up Next")
        exitPlayer()
        return
    end if
    if (m.isEpisode or m.shuffle <> invalid) and m.nextEpisode <> invalid then
        if m.endedEarly = true then
            if not m.upNext.visible then showUpNext(true) else renderUpNext()
            cancelUpNextCountdown()
            m.unPlayBtn.text = Tx("Play Next Up")
            return
        end if
        if m.upNext.visible and m.countdownToEnd and m.countdown >= 0 then
            ' The card's countdown was the time left in this item: it ran to the end of the stream.
            cancelUpNextCountdown()
            if m.autoAdvances = invalid then m.autoAdvances = 0
            m.autoAdvances = m.autoAdvances + 1
            playNext()
            return
        end if
        if not m.upNext.visible then
            showUpNext()
        else if not m.upNextShown then
            ' Opened by hand without a countdown: the end of the stream arms it now
            ' (TvPlayerViewModel.onApproachingEnd(videoEnded) after onUserRequestedNextUp).
            m.upNextShown = true
            armUpNextCountdown()
            renderUpNext()
        end if
        if m.countdown < 0 and m.shuffle = invalid then
            ' No auto-play: wait for the user on the overlay.
            m.unEyebrow.text = Tx("FINISHED")
        end if
        return
    end if
    if m.shuffle <> invalid then
        ' Nothing else in the shuffle can play: the card shows Finished with Stop shuffling.
        if not m.upNext.visible then showUpNext() else renderUpNext()
        return
    end if
    exitPlayer()
end sub

' ---------- Progress and stop ----------

' Every 10 s while playing or paused, with is_paused, as Android TV's reporter does
' (PlaybackSessionLifecycle PROGRESS_REPORT_INTERVAL_MS): a long pause keeps the session alive and
' its position current. A failed post needs no resend: the next tick carries a newer position.
sub onProgressTick()
    if m.finished or m.plan = invalid then return
    sendProgress()
end sub

sub sendProgress()
    if m.sessionId = "" or m.closing then return
    inst = installationId()
    if inst = "" then return
    m.sequence = m.sequence + 1
    body = { installation_id: inst, sequence: m.sequence, position: m.position, is_paused: m.isPaused }
    Api_send("POST", "/api/v2/playback/" + Str_urlEncode(m.sessionId) + "/progress", body, "onProgressResult", { sid: m.sessionId })
end sub

sub onProgressResult(event as object)
    resp = Api_result(event)
    ' Only answers about the session playing now count: a late 404/410 for the previous episode's
    ' session must not end this one (or leave the player).
    if resp.context = invalid or Str_orEmpty(resp.context.sid) <> m.sessionId or m.sessionId = "" then return
    if isSessionEndedByServer(resp) then
        leaveServerEndedSession(resp, "progress")
        return
    end if
    if resp.status = 404 or resp.status = 410 then
        ' The session is gone on the server (expired after a long pause, a server restart): start a
        ' new one at the position, so the rest of the viewing is still recorded. After 3 renewals
        ' (or when nothing can be started) reporting stops, as before.
        Diag_log("[siku-playback] progress answered status=" + Str_orEmpty(resp.status))
        if not renewSession("progress " + Str_orEmpty(resp.status)) then m.sessionId = ""
    end if
end sub

' renew: { at, audioId, subtitleTrackId, paused, stopped (a reconnect's: the video is stopped) }.
' The server no longer knows this playback session (404 to a progress post or a reconnect: an
' expired session, a server restart): a new start at the position, with the tracks playing now,
' at most 3 times per playback. Silo Android TV renews the same way (MissingSessionRenewal:
' loadContent at the position, no Rewind on Resume), and Silo-Server/silo-roku (AGPL-3.0,
' source/playback/session.bs restart, MAX_RESTARTS 3). There is no sessionless progress route in
' v2. False when no renewal was started.
function renewSession(reason as string) as boolean
    if m.closing or m.finished or m.plan = invalid then return false
    inst = installationId()
    if inst = "" then return false
    if m.renewals >= 3 then
        Diag_log("[siku-playback] session lost again (" + reason + "); not renewing after 3 renewals")
        return false
    end if
    m.renewals = m.renewals + 1
    audioId = ""
    sel = m.plan.selected_tracks
    if sel <> invalid and Type(sel) = "roAssociativeArray" and sel.audio <> invalid and Type(sel.audio) = "roAssociativeArray" then
        audioId = Str_orEmpty(sel.audio.id)
        if audioId = "" and sel.audio.index <> invalid then audioId = Tracks_audioId(m.fileId, Int(Num_or(sel.audio.index, 0)))
    end if
    m.renew = { at: m.position, audioId: audioId, subtitleTrackId: Subs_selectedTrackId(), paused: m.isPaused, stopped: reason = "reconnect" }
    Diag_log("[siku-playback] session not found on the server (" + reason + "); starting a new one at " + Int(m.position).ToStr() + " s (renewal " + m.renewals.ToStr() + ")")
    ' Answers about the lost session (replans, progress) are dropped from here on.
    m.sessionId = ""
    m.attemptId = m.di.GetRandomUUID()
    m.retriedInstall = false
    m.replanPending = false
    m.pendingAudioIndex = -1
    Replan_clear("renewal")
    Recovery_reset()
    startSession(inst)
    return true
end function

' The server ended this session for good (PlaybackServerEnd.brs): 410 playback_session_ended, an
' administrator stopped it while the server could not tell the player directly (Android TV
' isPlaybackSessionEnded, #548), or 410 playback_session_paused_timeout, it stayed paused past the
' administrator's limit (Silo Android #1043, silo-roku #107). Renewing would undo that stop.
function isSessionEndedByServer(resp as object) as boolean
    return PlaybackEnd_reason(resp) <> ""
end function

' Leaves the player the way a remote stop does, saying why once on the screen it returns to (the
' toast draws over every screen). The session is already over on the server, so no DELETE is sent
' for it, no renewal or new attempt follows, and Up Next does not carry on. via names the answer
' (progress, replan kind, seek_reanchor, subtitle_adopt) for the console line.
sub leaveServerEndedSession(resp as object, via as string)
    if m.closing then return
    reason = PlaybackEnd_reason(resp)
    if reason = "" then reason = "session_ended"
    Diag_log("[siku-playback] the server ended this playback session reason=" + reason + " via=" + via + " at " + Int(m.position).ToStr() + " s paused=" + PlaybackCaps_str(m.isPaused) + "; leaving playback without a stop")
    m.sessionId = ""
    m.progressTimer.control = "stop"
    ' A full sentence the viewer reads on the screen the player returns to, after the player closes.
    if m.global.hasField("toastSeconds") then m.global.toastSeconds = 6
    m.global.toast = PlaybackEnd_notice(reason)
    exitPlayer()
end sub

' DELETE the session with a final sample. Safe to call twice. True when a DELETE was sent (its
' answer, onStopped, then finishes a close).
function stopSession() as boolean
    if m.sessionId = "" then return false
    inst = installationId()
    sid = m.sessionId
    m.sessionId = ""
    m.progressTimer.control = "stop"
    if inst = "" then return false
    if m.stopId = "" then m.stopId = m.di.GetRandomUUID()
    m.sequence = m.sequence + 1
    body = { installation_id: inst, stop_id: m.stopId, sequence: m.sequence, position: m.position, is_paused: true }
    m.stopSid = sid
    ' MainScene delivers it (PlaybackJobs.brs) and sends it again after a failure, after this
    ' screen is gone too, so Continue Watching gets the final position; stopAnswered tells this
    ' screen when the first try was answered.
    scene = m.top.getScene()
    job = { sid: sid, body: body, baseUrl: Str_orEmpty(m.global.session.serverUrl), identity: PlaybackJobs_identity(m.global.session), player: m.top }
    if scene <> invalid and PlaybackCaps_truthy(scene.callFunc("playbackStop", job)) then return true
    Api_send("DELETE", "/api/v2/playback/" + Str_urlEncode(sid), body, "onStopped", { sid: sid })
    return true
end function

sub onStopped(event as object)
    resp = Api_result(event)
    ' Only the DELETE sent for this close finishes it (not the previous episode's, sent by playInPlace).
    if resp.context = invalid or Str_orEmpty(resp.context.sid) <> Str_orEmpty(m.stopSid) then return
    if m.closing then finishClose()
end sub

' MainScene's PlaybackJobs answered the first try of a stop this screen handed it.
sub onStopAnswered()
    if m.top.stopAnswered <> Str_orEmpty(m.stopSid) then return
    if m.closing then finishClose()
end sub

' The viewer left with the TV's remote (Back, Close, Up Next's Back, Stop shuffling, a voice
' "stop"): once the stop lands, a phone-started title hands control back to the TV (Remote_tvTookBack).
sub viewerExit()
    if m.closing then return
    m.viewerLeft = true
    exitPlayer()
end sub

sub exitPlayer()
    if m.closing then return
    recordSeriesReturn()
    m.closing = true
    Remote_release()
    m.global.homeDirty = true
    m.countdownTimer.control = "stop"
    m.holdTimer.control = "stop"
    m.hideTimer.control = "stop"
    m.subsSyncTimer.control = "stop"
    m.subsAiTimer.control = "stop"
    m.subsProviderTimer.control = "stop"
    AiLive_close("player_closed")
    m.subsCheckTimer.control = "stop"
    m.subsLoadTimer.control = "stop"
    m.subsLoading.visible = false
    HoldSeek_stop()
    Trickplay_reset()   ' empties the sheet Posters (texture memory)
    Bufq_onStopped()
    m.bufqTimer.control = "stop"
    if m.video.hasField("bufferingStatus") then m.video.unobserveField("bufferingStatus")
    if m.video.hasField("downloadedSegment") then m.video.unobserveField("downloadedSegment")
    m.video.control = "stop"
    m.video.visible = false
    ' Wait (at most stopTimeout) only for a DELETE that was actually sent.
    if stopSession() then
        m.stopTimeout.control = "start"
    else
        finishClose()
    end if
end sub

' Memory warning while the player is on top (BaseScreen.onMemoryPressure): drop the seek-preview
' sheets; they reload on the next scrub.
sub onMemoryPressure(level as integer)
    if level > 0 and m.tp <> invalid then Trickplay_dropSheets()
end sub

' Covered or removed without going through Back (e.g. a stack reset after the session
' expired): stop the video and close the server playback session.
sub onScreenHidden()
    if m.closing then return
    recordSeriesReturn()
    m.closing = true
    Remote_release()
    m.closed = true
    m.global.homeDirty = true
    m.countdownTimer.control = "stop"
    m.holdTimer.control = "stop"
    m.hideTimer.control = "stop"
    m.subsSyncTimer.control = "stop"
    m.subsAiTimer.control = "stop"
    m.subsProviderTimer.control = "stop"
    AiLive_close("player_closed")
    HoldSeek_stop()
    Trickplay_reset()
    Bufq_onStopped()
    m.bufqTimer.control = "stop"
    m.video.control = "stop"
    stopSession()
end sub

sub finishClose()
    if m.closed = true then return
    m.closed = true
    m.stopTimeout.control = "stop"
    if m.viewerLeft = true then Remote_tvTookBack()
    Nav_close(m.seriesReturn)
end sub

' As the player closes: the episode the series page below lands on (Silo Android #802). The one
' on screen, or the one Up Next offers once this one reached its credits or end; never a shuffle
' pick. Only while the identity that launched the player is still signed in.
sub recordSeriesReturn()
    m.seriesReturn = invalid
    w = m.watch
    if w = invalid or Type(w) <> "roAssociativeArray" or m.isExtra = true then return
    ' m.isEpisode is set by the watch answer; typed check, it may be missing (skill pitfall 16).
    if not SeriesReturn_isTrue(m.isEpisode) then return
    t = SeriesReturn_target({
        seriesId: Str_orEmpty(w.series_id)
        itemId: m.itemId
        seasonNumber: w.season_number
        episodeNumber: w.episode_number
        nextEpisode: m.nextEpisode
        shuffle: m.shuffle <> invalid
        reached: m.reachedCreditsOrEnd = true
        launchIdentity: m.launchIdentity
        identity: SeriesReturn_identity(m.global.session)
    })
    if t = invalid then
        Diag_log("[siku-playback] series return not recorded (no series or another identity)")
        return
    end if
    m.seriesReturn = t
    Diag_log("[siku-playback] series return recorded episode=" + SeriesReturn_tag(t) + " reason=" + t.reason)
end sub

' Shows or hides the buffering overlay. The spinner's own `visible` is toggled too, so its
' repeating Animation stops while video plays (hiding only the parent would leave it running).
sub setBuffering(on as boolean)
    m.bufferingGroup.visible = on
    m.bufferSpinner.visible = on
end sub

sub showError(msg as string)
    HoldSeek_stop()
    setBuffering(false)
    m.controls.visible = false
    m.hud.visible = false
    m.skipGroup.visible = false
    ' Nothing stays over the error: an open picker or subtitle dialog would take every key first
    ' (onKeyEvent) and leave Retry unreachable, and Up Next's countdown must not play on under it.
    m.picker.visible = false
    if m.subsDialog.visible then
        m.subs.dialog = ""
        m.subsDialog.visible = false
    end if
    cancelUpNextCountdown()
    if m.upNext.visible then
        m.upNext.visible = false
        restoreVideoPane()
    end if
    m.bufqPill.visible = false
    m.bufqFocused = false
    m.progressTimer.control = "stop"
    m.errorLabel.text = msg
    m.errorGroup.visible = true
    m.retryBtn.setFocus(true)
end sub

' ---------- Transport ----------

sub togglePlay()
    viewerInteracted()
    st = m.video.state
    if st = "paused" then
        m.video.control = "resume"
    else if st = "playing" or st = "buffering" then
        m.video.control = "pause"
    end if
    rearmHide()
end sub

' player.video_skip_back/forward_seconds (profile setting, revision 9) with the device pref as fallback.
function skipBackSeconds() as integer
    return Settings_skipBackSeconds()
end function

function skipForwardSeconds() as integer
    return Settings_skipForwardSeconds()
end function

sub onSkipBack()
    skipBy(-skipBackSeconds())
end sub

sub onSkipForward()
    skipBy(skipForwardSeconds())
end sub

sub skipBy(delta as integer)
    if m.plan = invalid then return
    viewerInteracted()
    ' From where a re-anchor in flight (or queued) is going, so quick presses add up.
    seekToSource(seekBase() + delta)
    if delta < 0 then
        showFeedback("-" + Abs(delta).ToStr() + "s")
    else
        showFeedback("+" + delta.ToStr() + "s")
    end if
    rearmHide()
end sub

sub showFeedback(text as string)
    m.feedbackLabel.text = text
    m.feedbackGroup.visible = true
    m.feedbackTimer.control = "stop"
    m.feedbackTimer.control = "start"
end sub

sub hideFeedback()
    m.feedbackGroup.visible = false
end sub

' ---------- Controls overlay ----------

function transportButtons() as object
    out = []
    for each b in [m.skipBackBtn, m.playPauseBtn, m.skipFwdBtn, m.upNextBtn, m.subtitlesBtn, m.tuneBtn, m.closeBtn]
        if b.visible then out.Push(b)
    end for
    return out
end function

sub layoutTransport()
    ' Left group at x 0; right group right-aligned at 1600.
    x = 1600
    for each b in [m.closeBtn, m.tuneBtn, m.subtitlesBtn, m.upNextBtn]
        if b.visible then
            x = x - 88
            b.translation = [x, 0]
            x = x - 10
        end if
    end for
end sub

sub showControls()
    ' A shuffle offers no sequential next on the transport row.
    m.upNextBtn.visible = m.nextEpisode <> invalid and m.shuffle = invalid
    layoutTransport()
    ' Position ticks leave the hidden scrubber alone (onVideoPosition); a re-anchor in flight shows its target.
    if not m.scrubbing and m.reanchorBusy <> true then m.scrubber.position = m.position
    m.controls.visible = true
    ' The controls open on the scrubber or the transport row, never on a pill that comes back with them.
    if m.controlsZone = "skip" then m.controlsZone = "scrubber"
    positionSkipPill()
    skipSync()
    focusControls()
    rearmHide()
end sub

sub focusControls()
    if m.controlsZone = "scrubber" then
        m.scrubber.setFocus(true)
    else if m.controlsZone = "skip" and m.skipGroup.visible then
        m.skipBtn.setFocus(true)
    else
        m.controlsZone = "transport"
        btns = transportButtons()
        if m.transportIndex >= btns.Count() then m.transportIndex = 0
        if btns.Count() > 0 then btns[m.transportIndex].setFocus(true)
    end if
end sub

sub hideControls()
    if m.scrubbing then
        ' Don't hide mid-scrub; just re-arm.
        rearmHide()
        return
    end if
    m.controls.visible = false
    m.hideTimer.control = "stop"
    positionSkipPill()
    skipSync()
    if not m.hud.visible and not m.upNext.visible and not m.errorGroup.visible and not m.picker.visible and not m.subsDialog.visible then
        if m.bufqPill.visible then
            m.bufqFocused = true
            m.bufqPrimary.setFocus(true)
        else if m.skipGroup.visible and m.skipBtn.visible then
            m.skipBtn.setFocus(true)
        else
            m.focusSink.setFocus(true)
        end if
    end if
end sub

sub rearmHide()
    if not m.controls.visible then return
    m.hideTimer.control = "stop"
    m.hideTimer.control = "start"
end sub

sub onSubtitlesButton()
    openPicker("subtitle")
end sub

sub onTuneButton()
    openHud(0)
end sub

sub onUpNextButton()
    if m.nextEpisode = invalid or m.shuffle <> invalid then return
    m.upNextDismissed = false
    showUpNext(true)
end sub

' Scrubber: Left/Right nudge ±10 s; holding accelerates; OK commits.
sub beginScrub()
    if not m.scrubbing then
        m.scrubbing = true
        m.scrubPos = m.position
        m.scrubber.scrubPosition = m.scrubPos
        m.scrubber.scrubbing = true
    end if
end sub

sub nudgeScrub(direction as integer)
    beginScrub()
    m.holdDirection = direction
    m.holdTicks = 0
    m.scrubber.rateLabel = ""
    applyScrubDelta(direction * 10)
    m.holdTimer.control = "start"
    rearmHide()
end sub

sub onHoldTick()
    m.holdTicks = m.holdTicks + 1
    stepSec = 10
    rate = ""
    if m.holdTicks > 12 then
        stepSec = 120
        rate = "8x"
    else if m.holdTicks > 6 then
        stepSec = 60
        rate = "4x"
    else if m.holdTicks > 2 then
        stepSec = 30
        rate = "2x"
    end if
    m.scrubber.rateLabel = rate
    applyScrubDelta(m.holdDirection * stepSec)
    rearmHide()
end sub

sub applyScrubDelta(delta as integer)
    p = m.scrubPos + delta
    if p < 0 then p = 0
    if m.duration > 0 and p > m.duration then p = m.duration
    m.scrubPos = p
    m.scrubber.scrubPosition = p
    Trickplay_show(p, "card")
    placeScrubPreview()
end sub

sub endHold()
    m.holdTimer.control = "stop"
    m.scrubber.rateLabel = ""
    placeScrubPreview()
end sub

' Keeps the seek preview card over the scrubber's puck (and above the rate chip while it shows).
sub placeScrubPreview()
    if not m.scrubbing then return
    t = m.scrubber.translation
    Trickplay_placeCard(Int(t[0]), Int(t[1]), m.scrubber.width, m.scrubber.puckX, m.scrubber.rateLabel <> "")
end sub

sub commitScrub()
    endHold()
    if m.scrubbing then
        m.scrubbing = false
        m.scrubber.scrubbing = false
        Trickplay_show(invalid, "")
        viewerInteracted()
        seekToSource(m.scrubPos)
    end if
    rearmHide()
end sub

sub cancelScrub()
    endHold()
    m.scrubbing = false
    m.scrubber.scrubbing = false
    m.scrubber.position = m.position
    Trickplay_show(invalid, "")
end sub

' ---------- Skip intro / credits ----------

function markerLabel(kind as string) as string
    if kind = "credits" then return Tx("Skip Credits")
    if kind = "recap" then return Tx("Skip Recap")
    return Tx("Skip Intro")
end function

sub checkMarkers()
    ' Runs on every position tick: nothing to do for a title without markers. While a re-anchor is
    ' in flight the node still reports the old stream's position.
    if m.markers.Count() = 0 and m.skipOffer = invalid then return
    if m.reanchorBusy = true then return
    skipEvent({ type: "position", seconds: m.position })
end sub

' Whether something hides the skip pill (its timer held): Up Next, the player panel, a picker or
' dialog, the error screen.
function skipCovered() as boolean
    return m.upNext.visible or m.hud.visible or m.picker.visible or m.subsDialog.visible or m.errorGroup.visible
end function

' Passes one event to the skip pills (SkipOffer.brs), carries out its seeks, prints its decisions and
' redraws the pill. True when the event was the pill's (Back on a timed pill).
function skipEvent(ev as object) as boolean
    s = m.skipOffer
    if s = invalid then
        if m.markers = invalid or m.markers.Count() = 0 then return false
        ' playback.intro_skip_mode (never | ask | always) and playback.auto_skip_credits, from the
        ' server, read once per playback (each read copies m.global.settings).
        if m.markerPrefs = invalid then m.markerPrefs = { mode: Settings_introSkipMode(), credits: Settings_autoSkipCredits() }
        s = SkipOffer_new(m.markers, m.markerPrefs)
        s.playerState = Str_orEmpty(m.video.state)
        s.played = m.mountPlayed = true
        m.skipOffer = s
    end if
    ev.now = m.skipClock.TotalMilliseconds()
    ev.controls = m.controls.visible
    ev.covered = skipCovered()
    out = SkipOffer_event(s, ev)
    for each line in s.log
        Diag_log("[siku-playback] " + line)
    end for
    s.log = []
    consumed = false
    m.skipApplying = true
    for each c in out
        if c.type = "seek" then
            seekToSource(c.seconds)
        else if c.type = "consumed" then
            consumed = true
        end if
    end for
    m.skipApplying = false
    renderSkip()
    return consumed
end function

' The controls, a panel or Up Next changed: the pill shows, hides or comes back accordingly.
sub skipSync()
    if m.skipOffer <> invalid then skipEvent({ type: "sync" })
end sub

sub onSkipTick()
    if m.skipOffer = invalid then
        skipTimerRun(false)
        return
    end if
    skipEvent({ type: "tick" })
end sub

' Draws SkipOffer_view: the label, the timer fill, the place. Focus goes to a timed pill as it
' appears (not while a seek is chosen or a panel is open), never to the returned one, and from a
' pill whose timer ran out under focus to the scrubber.
sub renderSkip()
    v = SkipOffer_view(m.skipOffer)
    if v = invalid then
        skipTimerRun(false)
        m.skipShownKey = ""
        if m.skipGroup.visible then skipPillGone()
        return
    end if
    shownKey = v.key + "|u"
    if v.watch then
        shownKey = v.key + "|w"
    else if v.timed then
        shownKey = v.key + "|t"
    end if
    appeared = shownKey <> m.skipShownKey
    hadFocus = m.skipBtn.hasFocus()
    if appeared then
        m.skipShownKey = shownKey
        if v.watch then
            showSkippedCaption(v.kind)
        else
            m.skippedCaption.visible = false
            m.skipBtn.text = markerLabel(v.kind)
        end if
    end if
    if v.timed then m.skipBtn.timerFill = v.progress else m.skipBtn.timerFill = -1.0
    m.skipGroup.visible = true
    positionSkipPill()
    if appeared then
        if v.timed then
            if m.controls.visible then
                if not m.scrubbing then
                    m.controlsZone = "skip"
                    m.skipBtn.setFocus(true)
                end if
            else if not m.hud.visible and not m.upNext.visible and not m.picker.visible and not m.subsDialog.visible then
                m.skipBtn.setFocus(true)
            end if
        else if hadFocus and m.controls.visible then
            ' The timer ran out under focus with the controls up: the pill stays, focus goes on.
            m.controlsZone = "scrubber"
            focusControls()
        end if
    end if
    skipTimerRun(v.timed)
end sub

sub skipTimerRun(running as boolean)
    if running = m.skipTimerOn then return
    m.skipTimerOn = running
    if running then m.skipTimer.control = "start" else m.skipTimer.control = "stop"
end sub

' "Intro skipped" over Watch Intro after an automatic skip (and the same for a recap or credits).
sub showSkippedCaption(kind as string)
    if kind = "recap" then
        m.skippedCaption.text = Tx("Recap skipped")
        m.skipBtn.text = Tx("Watch Recap")
    else if kind = "credits" then
        m.skippedCaption.text = Tx("Credits skipped")
        m.skipBtn.text = Tx("Watch Credits")
    else
        m.skippedCaption.text = Tx("Intro skipped")
        m.skipBtn.text = Tx("Watch Intro")
    end if
    m.skippedCaption.visible = true
end sub

' The pill went (SkipOffer decided, or something covers it): focus it had moves on.
sub skipPillGone()
    hadFocus = m.skipBtn.hasFocus()
    m.skipGroup.visible = false
    m.skippedCaption.visible = false
    m.skipBtn.timerFill = -1.0
    if hadFocus then
        ' With the controls up focus goes to the scrubber, as Android TV's pill hand-off does (#928).
        if m.controls.visible then
            m.controlsZone = "scrubber"
            focusControls()
        else
            m.focusSink.setFocus(true)
        end if
    end if
end sub

sub positionSkipPill()
    bottom = 112
    if m.controls.visible then bottom = 400
    w = m.skipBtn.width
    x = 1920 - 64 - w
    y = 1080 - bottom - 72
    m.skipBtn.translation = [x, y]
    m.skippedCaption.translation = [1920 - 64 - 400, y - 40]
end sub

' OK on the pill, timed or returned: Skip seeks past the range and resolves it; Watch seeks back.
sub onSkipPill()
    viewerInteracted()
    skipEvent({ type: "press" })
    if m.controls.visible then rearmHide()
end sub

' ---------- Next episode (docs/api-spec.md §8.6) ----------

sub resolveNextEpisode()
    w = m.watch
    sid = Str_orEmpty(w.series_id)
    if sid = "" or w.season_number = invalid or w.episode_number = invalid then return
    m.nextSeriesId = sid
    m.nextPool = []
    m.nextPending = 0
    ' Each lookup has its own number: a Retry or the next episode starts another, and answers of an
    ' earlier one (which may arrive after m.watch was cleared) are dropped.
    if m.nextLookup = invalid then m.nextLookup = 0
    m.nextLookup = m.nextLookup + 1
    Api_get("/api/v2/catalog/series/" + Str_urlEncode(sid) + "/seasons", { include_artwork: "false" }, "onNextSeasons", { forItem: m.itemId, attempt: m.nextLookup })
end sub

' The answer belongs to the lookup in progress for the item playing now.
function nextLookupCurrent(resp as object) as boolean
    if m.closing or m.watch = invalid or m.nextLookup = invalid then return false
    ctx = resp.context
    if ctx = invalid or Type(ctx) <> "roAssociativeArray" then return false
    return Str_orEmpty(ctx.forItem) = m.itemId and Int(Num_or(ctx.attempt, -1)) = m.nextLookup
end function

sub onNextSeasons(event as object)
    resp = Api_result(event)
    if not nextLookupCurrent(resp) then return
    if not resp.ok or resp.data = invalid then return
    cur = Int(Content_num(m.watch.season_number))
    seasons = Arr_or(resp.data.items)
    toLoad = [cur]
    ' The next regular season (never specials unless we're already in specials). Specials are season
    ' zero or a season flagged is_specials whatever its number (Silo Android #929).
    nextNum = invalid
    for each s in seasons
        flagged = s.is_specials
        if s.season_number <> invalid and not ((Type(flagged) = "roBoolean" or Type(flagged) = "Boolean") and flagged) then
            n = Int(Content_num(s.season_number))
            if n > cur and (n <> 0) then
                if nextNum = invalid or n < nextNum then nextNum = n
            end if
        end if
    end for
    if nextNum <> invalid then toLoad.Push(nextNum)
    m.nextPending = toLoad.Count()
    for each n in toLoad
        Api_get("/api/v2/catalog/series/" + Str_urlEncode(m.nextSeriesId) + "/seasons/" + n.ToStr() + "/episodes", { image_size: "medium" }, "onNextEpisodes", { forItem: m.itemId, attempt: m.nextLookup })
    end for
end sub

sub onNextEpisodes(event as object)
    resp = Api_result(event)
    if not nextLookupCurrent(resp) then return
    m.nextPending = m.nextPending - 1
    if resp.ok and resp.data <> invalid then
        for each ep in Arr_or(resp.data.items)
            m.nextPool.Push(ep)
        end for
    end if
    if m.nextPending > 0 then return
    cs = Int(Content_num(m.watch.season_number))
    ce = Int(Content_num(m.watch.episode_number))
    best = invalid
    bestS = 0
    bestE = 0
    for each ep in m.nextPool
        if ep.season_number <> invalid and ep.episode_number <> invalid then
            sn = Int(Content_num(ep.season_number))
            en = Int(Content_num(ep.episode_number))
            if sn > cs or (sn = cs and en > ce) then
                if best = invalid or sn < bestS or (sn = bestS and en < bestE) then
                    best = ep
                    bestS = sn
                    bestE = en
                end if
            end if
        end if
    end for
    m.nextEpisode = best
    m.nextIsEpisode = true
    if m.controls.visible then
        m.upNextBtn.visible = best <> invalid
        layoutTransport()
    end if
end sub

' ---------- On Deck (silo-android #541, TvOnDeckItems.kt) ----------

' Other items in progress for the Up Next overlay: home continue-watching sections minus this item
' and its series, de-duplicated, at most 12, and only items with 16:9 art.
sub loadOnDeck()
    Api_get("/api/v2/home/sections", { image_size: "medium" }, "onOnDeck", { forItem: m.itemId })
end sub

sub onOnDeck(event as object)
    resp = Api_result(event)
    if m.closing or resp.context = invalid or resp.context.forItem <> m.itemId then return
    if not resp.ok or Type(resp.data) <> "roAssociativeArray" then return
    seriesId = ""
    if m.watch <> invalid then seriesId = Str_orEmpty(m.watch.series_id)
    out = []
    seen = {}
    for each sec in Arr_or(resp.data.sections)
        st = ""
        if Type(sec) = "roAssociativeArray" then st = LCase(Str_orEmpty(sec.section_type))
        if st = "continue_watching" or st = "in_progress" or st = "next_up" then
            for each it in Arr_or(sec.items)
                if Type(it) = "roAssociativeArray" and out.Count() < 12 then
                    cid = Str_orEmpty(it.content_id)
                    t = LCase(Str_orEmpty(it.type))
                    sameSeries = seriesId <> "" and Str_orEmpty(it.series_id) = seriesId
                    if cid <> "" and cid <> m.itemId and not sameSeries and not seen.DoesExist(cid) and (t = "movie" or t = "episode") and not Str_isEmpty(it.backdrop_url) then
                        seen[cid] = true
                        out.Push(onDeckCard(it))
                    end if
                end if
            end for
        end if
    end for
    m.onDeck = out
    if out.Count() > 0 then m.onDeckRow.content = Content_rows([{ id: "ondeck", title: "", style: "landscape", items: out }], 32)
    if m.upNext.visible then
        layoutUpNext()
        renderUpNext()
    end if
end sub

' On Deck shows each item's backdrop (Android TV's artUrl), not an episode's own still.
function onDeckCard(it as object) as object
    card = AA_copy(it)
    card.Delete("still_url")
    return card
end function

function onDeckShown() as boolean
    return m.onDeck.Count() > 0 and m.shuffle = invalid
end function

sub onOnDeckSelected()
    sel = m.onDeckRow.rowItemSelected
    if sel = invalid or sel.Count() < 2 or sel[1] >= m.onDeck.Count() then return
    it = m.onDeck[sel[1]]
    title = Str_orEmpty(it.title)
    if LCase(Str_orEmpty(it.type)) = "episode" and not Str_isEmpty(it.series_title) then title = it.series_title
    ' No start position: the player reads the saved one, which may be newer than this snapshot.
    m.autoAdvances = 0
    playInPlace({ itemId: Str_orEmpty(it.content_id), title: title, itemType: Str_orEmpty(it.type) })
end sub

' ---------- Shuffle (shuffle-api-v2.md "Player rules") ----------

function shufflePath() as string
    return "/api/v2/shuffles/" + Str_urlEncode(m.shuffle.id)
end function

' Records a shuffle response: a success replaces the last pick; 409 means nothing in the scope
' can play any more; other failures keep the last pick.
sub shuffleRecord(resp as object)
    if m.shuffle = invalid then return
    if resp.ok and resp.data <> invalid and Type(resp.data) = "roAssociativeArray" then
        m.shuffle.latest = resp.data
        m.shuffle.exhausted = false
    else if resp.status = 409 then
        m.shuffle.exhausted = true
    end if
end sub

' The advance that started this item already returned its next pick; otherwise read the shuffle.
sub resolveShuffleNext()
    sh = m.shuffle
    if sh = invalid then return
    if sh.latest <> invalid and sh.latest.current <> invalid and Str_orEmpty(sh.latest.current.content_id) = m.itemId then
        publishShuffleNext()
        return
    end if
    Api_get(shufflePath(), { image_size: "large" }, "onShuffleRead", { forItem: m.itemId })
end sub

sub onShuffleRead(event as object)
    resp = Api_result(event)
    if m.closing or m.shuffle = invalid then return
    if resp.context <> invalid and resp.context.forItem <> m.itemId then return
    shuffleRecord(resp)
    publishShuffleNext()
end sub

' Publishes the shuffle's pick after the item playing, or the finished state when there is none.
sub publishShuffleNext()
    sh = m.shuffle
    if sh = invalid then return
    nxt = invalid
    if not sh.exhausted then nxt = Shuffle_nextAfter(sh.latest, m.itemId)
    m.nextEpisode = nxt
    m.nextIsEpisode = nxt <> invalid and LCase(Str_orEmpty(nxt.type)) = "episode"
    if m.upNext.visible then
        renderUpNext()
        if nxt = invalid then
            cancelUpNextCountdown()
        else if m.finished and m.countdown < 0 and autoPlayNext() then
            ' A new pick at the end restarts the countdown.
            startCountdown()
        end if
    end if
end sub

' Up Next "Play Now" / countdown in a shuffle: move the shuffle past the item that played and play
' the returned `current` from the beginning. The server moves on only while that item is still
' current, so a repeated press plays the same pick.
sub advanceShuffle()
    if m.shuffle = invalid or m.nextEpisode = invalid then return
    if m.shuffleAdvancing or m.shufflePicking then return
    m.shuffleAdvancing = true
    cancelUpNextCountdown()
    m.unPlayBtn.text = Tx("Play Next Up")
    Api_send("POST", shufflePath() + "/advance", { from_content_id: m.itemId }, "onShuffleAdvanced", { forItem: m.itemId })
end sub

sub onShuffleAdvanced(event as object)
    resp = Api_result(event)
    m.shuffleAdvancing = false
    if m.closing or m.shuffle = invalid then return
    if resp.context <> invalid and resp.context.forItem <> m.itemId then return
    shuffleRecord(resp)
    if resp.ok and resp.data <> invalid and resp.data.current <> invalid then
        cur = resp.data.current
        playInPlace({ itemId: Str_orEmpty(cur.content_id), title: Str_orEmpty(cur.title), itemType: Str_orEmpty(cur.type), startPosition: 0, shuffleId: m.shuffle.id })
    else if m.shuffle.exhausted then
        publishShuffleNext()
    else
        m.global.toast = Tx("Couldn't continue the shuffle.")
    end if
end sub

' Up Next "Pick Another": the server replaces the announced pick.
sub pickAnother()
    sh = m.shuffle
    if sh = invalid or sh.latest = invalid or sh.latest["next"] = invalid then return
    if m.shufflePicking or m.shuffleAdvancing then return
    m.shufflePicking = true
    m.unPickBtn.text = Tx("Picking…")
    Api_send("POST", shufflePath() + "/skip", { next_content_id: Str_orEmpty(sh.latest["next"].content_id) }, "onShufflePicked", { forItem: m.itemId })
end sub

sub onShufflePicked(event as object)
    resp = Api_result(event)
    m.shufflePicking = false
    m.unPickBtn.text = Tx("Pick Another")
    if m.closing or m.shuffle = invalid then return
    if resp.context <> invalid and resp.context.forItem <> m.itemId then return
    shuffleRecord(resp)
    if not resp.ok and not m.shuffle.exhausted then
        m.global.toast = Tx("Couldn't pick another.")
        return
    end if
    publishShuffleNext()
end sub

' Up Next "Stop shuffling": ends the shuffle on the server and leaves the player, back to where
' the shuffle started. (Back keeps the shuffle on the server.)
sub stopShuffling()
    sh = m.shuffle
    if sh = invalid then return
    m.shuffle = invalid
    m.nextEpisode = invalid
    m.countdownTimer.control = "stop"
    Api_fire("DELETE", "/api/v2/shuffles/" + Str_urlEncode(sh.id))
    viewerExit()
end sub

' Up Next timing (Silo Android #994, NextUpPrompt): the card opens when playback crosses the
' profile's Show Next Up point, playback.next_up_prompt_seconds before the end of the file (0 = "At
' end": only when the stream ends, onFinished). Only the crossing counts, so resuming or seeking past
' the point does not open it; the end still does. Credits markers drive Skip Credits and no longer
' move this point. Playing into the closing credits (the last credits range, Markers_finalCreditsStart)
' still counts as finishing the episode for the series page, as the end does.
' prevPosition: the position before this reading.
sub checkUpNext(prevPosition as float)
    if not m.isEpisode and m.shuffle = invalid then return
    if m.duration <= 0 then return
    if not m.reachedCreditsOrEnd then
        creditsAt = Markers_finalCreditsStart(m.markers)
        if creditsAt >= 0 and prevPosition < creditsAt and m.position >= creditsAt then
            ' Recorded on its own: leaving during the closing credits returns the series page to the
            ' next episode, though Up Next waits for its point (Silo Android #802 / #994).
            m.reachedCreditsOrEnd = true
            Diag_log("[siku-playback] closing credits reached at " + Int(creditsAt).ToStr() + " s; the series page moves on")
        end if
    end if
    ' Next episode Off (playback.next_up_enabled false): no card at the point; the end closes the player.
    if nextUpOff() then return
    ' Read once per playback: each read copies m.global.settings, and this runs on every tick.
    if m.nextUpPromptSecs = invalid then m.nextUpPromptSecs = Settings_nextUpPromptSeconds()
    if NextUp_crossesPromptPoint(prevPosition, m.position, m.duration, m.nextUpPromptSecs) then
        m.upNextDue = true
        Diag_log("[siku-playback] up next point crossed at " + Int(m.position).ToStr() + " s (" + m.nextUpPromptSecs.ToStr() + " s before the end)")
    end if
    if m.upNextDue <> true then return
    if m.position < m.duration - m.nextUpPromptSecs then
        ' A seek back before the point while the card waited (a dialog was open): not due any more.
        m.upNextDue = false
        return
    end if
    if m.upNextShown or m.upNextDismissed then
        m.upNextDue = false
        return
    end if
    ' No next item yet (it may still be loading): the card opens once it is known.
    if m.nextEpisode = invalid then return
    ' A picker or subtitle dialog the viewer has open is left alone: the card shows on a later
    ' position tick once it closes (onFinished still closes it at the very end).
    if m.picker.visible or m.subsDialog.visible then return
    m.upNextDue = false
    if m.upNext.visible then
        ' The viewer opened the card by hand (no countdown): it stays theirs to choose from; the end of
        ' the stream still arms it (onFinished).
        Diag_log("[siku-playback] up next point crossed with the card open by hand; no countdown until the end")
        return
    end if
    showUpNext()
end sub

' Next episode Off (playback.next_up_enabled false, Silo Android #1270): applies to an episode outside a
' shuffle. Read once per playback.
function nextUpOff() as boolean
    if m.shuffle <> invalid or not m.isEpisode then return false
    if m.nextUpOffRead = invalid then
        m.nextUpOffRead = not Settings_nextUpEnabled()
        if m.nextUpOffRead then Diag_log("[siku-playback] next episode off (playback.next_up_enabled=false): no Up Next card")
    end if
    return m.nextUpOffRead
end function

' playback.auto_play_next (server, profile_device scope) with the device pref as fallback.
function autoPlayNext() as boolean
    return Settings_autoPlayNext()
end function

' Still Watching Prompt (Settings → Playback → Episodes): after N consecutive auto-advances the Up
' Next card waits for a key instead of counting down. 0 = never. Device-local, like Android TV.
function stillWatchingDue() as boolean
    threshold = Settings_passoutThreshold()
    if threshold <= 0 then return false
    if m.autoAdvances = invalid then m.autoAdvances = 0
    return m.autoAdvances >= threshold
end function

' Two anchors, as Silo Android TV's startNextUpCountdown: a card raised at the end of the stream
' counts 10 s down and then plays the next item; a card raised before the end (the Show Next Up
' point, Silo Android #994) shows the playback time left, so it freezes on pause and grows on a seek
' back, and the next item starts when this one finishes (onFinished), never cutting the end off.
sub startCountdown()
    m.countdownTimer.control = "stop"
    m.countdownToEnd = not m.finished
    if m.countdownToEnd then m.countdown = upNextSecondsLeft() else m.countdown = 10
    m.unPlayBtn.text = TxF("Play Next Up · {0}", [m.countdown])
    m.countdownTimer.control = "start"
end sub

' Whole seconds of playback left in this item (rounded up), for a pre-end Up Next countdown.
function upNextSecondsLeft() as integer
    remain = m.duration - m.position
    if remain <= 0 then return 0
    n = Int(remain)
    if n < remain then n = n + 1
    return n
end function

sub cancelUpNextCountdown()
    m.countdownTimer.control = "stop"
    m.countdown = -1
    m.countdownToEnd = false
end sub

' Starts the card's countdown when auto-play is on and the Still Watching Prompt is not due (it
' then waits for a key and the count starts over), else shows a plain Play Now.
sub armUpNextCountdown()
    if m.nextEpisode <> invalid and autoPlayNext() and not stillWatchingDue() then
        startCountdown()
    else
        if stillWatchingDue() then m.autoAdvances = 0
        cancelUpNextCountdown()
        m.unPlayBtn.text = Tx("Play Next Up")
    end if
end sub

' userRequested: the transport's Up Next button. Someone who opened the card is choosing, so no
' countdown starts (TvPlayerViewModel.onUserRequestedNextUp); only the end of the stream arms it
' later (m.upNextShown stays false until then; the Show Next Up point leaves it alone, #994).
sub showUpNext(userRequested = false as boolean)
    if m.nextEpisode = invalid and m.shuffle = invalid then return
    if not userRequested then m.upNextShown = true
    ' The end of the video (onFinished) does not wait for an open picker or subtitle dialog: it is
    ' closed so the card takes the keys (onKeyEvent gives an open dialog every key first).
    if m.picker.visible then m.picker.visible = false
    if m.subsDialog.visible then
        m.subs.dialog = ""
        m.subsDialog.visible = false
    end if
    hideControlsNow()
    m.hud.visible = false
    m.skipGroup.visible = false
    layoutUpNext()

    if userRequested then
        cancelUpNextCountdown()
        m.unPlayBtn.text = Tx("Play Next Up")
    else
        armUpNextCountdown()
    end if
    renderUpNext()
    m.upNext.visible = true
    m.upNextIndex = 0
    focusUpNext()
    ' As the card opens, read the shuffle again so the server can replace a pick that can no longer play.
    if m.shuffle <> invalid and not m.shuffleRefreshed then
        m.shuffleRefreshed = true
        Api_get(shufflePath(), { image_size: "large" }, "onShuffleRead", { forItem: m.itemId })
    end if
end sub

' Places the video pane, the panel and On Deck. With On Deck the overlay is one fixed screen, as on
' Android TV: a smaller pane and a tighter panel above the row along the bottom.
sub layoutUpNext()
    compact = onDeckShown()
    if compact then
        vx = 160
        vy = 150
        vw = 704
        vh = 396
        m.upNextPanel.translation = [920, 110]
        panelW = 840
        m.unOverview.maxLines = 2
    else
        vx = 160
        vy = 292
        vw = 880
        vh = 495
        m.upNextPanel.translation = [1136, 240]
        panelW = 620
        m.unOverview.maxLines = 4
    end if
    m.video.width = vw
    m.video.height = vh
    m.video.translation = [vx, vy]
    m.videoFrame.width = vw + 16
    m.videoFrame.height = vh + 16
    m.videoFrame.translation = [vx - 8, vy - 8]
    m.videoFrame.visible = true
    for each lbl in [m.unSeries, m.unEpisode, m.unMeta, m.unOverview]
        lbl.width = panelW
    end for
    m.onDeckGroup.visible = compact
    m.upNextCompact = compact
end sub

' The Up Next artwork: the next episode's still (a shuffled movie's backdrop), else the first On
' Deck item's art: an episode's series backdrop when its card carries one (#711), else its backdrop
' unless spoiler protection hides it. Protection withholds an unwatched episode's still (Spoilers.brs).
function upNextStillUrl(ep as dynamic) as string
    u = ""
    if ep <> invalid then u = Spoilers_wideImageUrl(ep)
    if u = "" and onDeckShown() then u = Spoilers_firstBackdropUrl(m.onDeck)
    return Url_resolve(u)
end function

' The Up Next synopsis; spoiler protection hides an unwatched episode's (Spoilers.brs).
function upNextOverviewText(ep as dynamic) as string
    if ep = invalid then return ""
    return Spoilers_overview(ep)
end function

' Fills the Up Next panel from m.nextEpisode (a next episode, or a shuffle's random pick).
sub renderUpNext()
    ep = m.nextEpisode
    sh = m.shuffle
    scopeLabel = ""
    if sh <> invalid then scopeLabel = Shuffle_scopeLabel(sh.latest)
    m.unScope.visible = scopeLabel <> ""
    if scopeLabel <> "" then
        m.unScopeLabel.text = TxF("Shuffling {0}", [scopeLabel])
        m.unScopeLabel.width = 0
        w = Int(Label_width(m.unScopeLabel)) + 48 + 16
        if w > 640 then w = 640
        m.unScopeLabel.width = w - 48 - 16
        m.unScopeBg.width = w
    end if

    if ep = invalid then
        ' Nothing follows.
        if m.finished then m.unEyebrow.text = Tx("FINISHED") else m.unEyebrow.text = Tx("MORE TO WATCH")
        m.unSeries.visible = false
        if m.finished then m.unEpisode.text = Tx("End of playback") else m.unEpisode.text = Tx("Almost finished")
        m.unMeta.text = ""
        if sh <> invalid then m.unOverview.text = Tx("Nothing else in this shuffle can play.") else m.unOverview.text = Tx("No next episode is available.")
    else
        if sh <> invalid then
            m.unEyebrow.text = Tx("UP NEXT AT RANDOM")
        else if m.finished and m.countdown >= 0 then
            m.unEyebrow.text = Tx("PLAYING NEXT")
        else
            m.unEyebrow.text = Tx("UP NEXT")
        end if
        title = Str_orEmpty(ep.title)
        if m.nextIsEpisode then
            series = Str_orEmpty(ep.series_title)
            if series = "" then series = m.seriesTitle
            m.unSeries.text = series
            m.unSeries.visible = series <> ""
            ' A sports game's air date in place of the code (Silo Android #1035): a shuffle pick from
            ' its own card's labels, the next episode from the playing /watch's.
            nextLabels = invalid
            if sh = invalid and m.watch <> invalid then nextLabels = m.watch.episode_labels
            tag = EpLabel_of(ep, "dotted", nextLabels)
            if title = "" then title = Tx("Next Episode")
            m.unEpisode.text = Str_joinDots([tag, title], "  ")
        else
            ' A shuffled movie has no series line; its own title heads the panel.
            m.unSeries.visible = false
            m.unEpisode.text = title
        end if
        meta = ""
        if Content_num(ep.runtime) > 0 then meta = TxF("{0} min", [Int(Content_num(ep.runtime))])
        m.unMeta.text = meta
        m.unOverview.text = upNextOverviewText(ep)
    end if
    art = upNextStillUrl(ep)
    m.unBackdrop.uri = art
    m.unBackdropGroup.visible = art <> ""
    m.unPlayBtn.visible = ep <> invalid
    m.unPickBtn.visible = sh <> invalid and ep <> invalid
    m.unKeepBtn.visible = not m.finished
    m.unStopBtn.visible = sh <> invalid
    layoutUpNextButtons()
end sub

' Stacks the visible buttons; the list drives Up/Down on the overlay.
sub layoutUpNextButtons()
    btns = []
    for each b in [m.unPlayBtn, m.unPickBtn, m.unKeepBtn, m.unBackBtn, m.unStopBtn]
        if b.visible then btns.Push(b)
    end for
    y = 420
    stepY = 94
    if btns.Count() > 3 then
        y = 400
        stepY = 86
    end if
    if m.upNextCompact = true then
        y = 340
        stepY = 84
    end if
    ' Keep Watching and Exit Playback share a row when both fit the panel, else they stack
    ' (Silo Android #1046, as on Apple TV).
    m.upNextPaired = m.unKeepBtn.visible and m.unBackBtn.visible and UpNext_pairFits(m.unKeepBtn.width, m.unBackBtn.width)
    paired = m.upNextPaired
    for each b in btns
        if paired and b.isSameNode(m.unBackBtn) then
            b.translation = [m.unKeepBtn.width + UpNext_pairGap(), m.unKeepBtn.translation[1]]
        else
            b.translation = [0, y]
            y = y + stepY
        end if
    end for
    m.upNextButtons = btns
    if m.upNextIndex = invalid or m.upNextIndex >= btns.Count() then m.upNextIndex = 0
end sub

sub focusUpNext()
    if m.upNextButtons.Count() = 0 then layoutUpNextButtons()
    if m.upNextButtons.Count() = 0 then return
    if m.upNextIndex >= m.upNextButtons.Count() then m.upNextIndex = 0
    m.upNextButtons[m.upNextIndex].setFocus(true)
end sub

sub onCountdownTick()
    if not m.upNext.visible then
        m.countdownTimer.control = "stop"
        return
    end if
    if m.countdownToEnd then
        ' The time left in the stream; the advance waits for the end (onFinished).
        m.countdown = upNextSecondsLeft()
        m.unPlayBtn.text = TxF("Play Next Up · {0}", [m.countdown])
        return
    end if
    m.countdown = m.countdown - 1
    if m.countdown <= 0 then
        m.countdownTimer.control = "stop"
        if m.autoAdvances = invalid then m.autoAdvances = 0
        m.autoAdvances = m.autoAdvances + 1
        playNext()
        return
    end if
    m.unPlayBtn.text = TxF("Play Next Up · {0}", [m.countdown])
end sub

sub restoreVideoPane()
    m.video.width = 1920
    m.video.height = 1080
    m.video.translation = [0, 0]
    m.videoFrame.visible = false
    m.unBackdropGroup.visible = false
end sub

sub keepWatching()
    cancelUpNextCountdown()
    m.upNext.visible = false
    m.upNextDismissed = true
    restoreVideoPane()
    if m.finished then
        exitPlayer()
        return
    end if
    m.focusSink.setFocus(true)
    skipSync()
end sub

'' The viewer paused, sought or skipped by hand (remote, voice, a phone's remote control): they are
' still watching, so the Still Watching count starts over (Silo Android #876). Automatic seeks (intro
' auto-skip, re-anchors) do not count.
sub viewerInteracted()
    if m.autoAdvances <> invalid and m.autoAdvances > 0 then Diag_log("[siku-playback] still watching count reset (viewer)")
    m.autoAdvances = 0
end sub

' Play Now pressed by hand: the viewer is still watching, so the auto-advance count starts over.
sub onPlayNowButton()
    m.autoAdvances = 0
    playNext()
end sub

sub playNext()
    ep = m.nextEpisode
    if ep = invalid then return
    if m.shuffle <> invalid then
        advanceShuffle()
        return
    end if
    playInPlace({ itemId: Str_orEmpty(ep.content_id), title: Str_orEmpty(ep.title) })
end sub

' Replaces the mounted item in place with another one, from the beginning.
sub playInPlace(newParams as object)
    m.countdownTimer.control = "stop"
    m.upNext.visible = false
    restoreVideoPane()
    stopSession()
    m.video.control = "stop"
    m.video.visible = true
    ' A phone-started title stays phone-started for the episodes it plays on to.
    if m.top.params <> invalid and PlaybackCaps_truthy(m.top.params.remote) then newParams.remote = true
    m.top.params = newParams
    resetPlaybackState()
    m.scrubber.position = 0
    m.scrubber.duration = 0
    m.scrubber.markers = []
    m.scrubber.chapters = []
    m.playPauseBtn.iconUri = "pkg:/images/icons/pause.png"
    startPipeline()
end sub

sub hideControlsNow()
    m.controls.visible = false
    m.hideTimer.control = "stop"
    cancelScrub()
end sub

' ---------- HUD ----------

function hudTabNames() as object
    names = ["Info", "Video", "Audio", "Subtitles"]
    if m.chapters.Count() > 0 then names.Push("Chapters")
    return names
end function

' The shown name of a panel tab (hudTabNames keeps English ids that the code compares).
function hudTabLabel(name as string) as string
    labels = { "Info": Tx("Info"), "Video": Tx("Video"), "Audio": Tx("Audio"), "Subtitles": Tx("Subtitles"), "Chapters": Tx("Chapters") }
    if labels.DoesExist(name) then return labels[name]
    return name
end function

sub openHud(tabIndex as integer)
    A11y_reset()
    hideControlsNow()
    m.skipGroup.visible = false
    names = hudTabNames()
    if tabIndex < 0 then tabIndex = 0
    if tabIndex >= names.Count() then tabIndex = names.Count() - 1
    m.hudTab = tabIndex
    m.hudTabsGroup.removeChildrenIndex(m.hudTabsGroup.getChildCount(), 0)
    m.hudTabs = []
    x = 0
    for i = 0 to names.Count() - 1
        chip = m.hudTabsGroup.createChild("DetailChip")
        chip.text = hudTabLabel(names[i])
        chip.height = 76
        chip.padX = 36
        chip.fontSize = 27
        chip.translation = [x, 0]
        chip.selected = (i = tabIndex)
        x = x + chip.width + 12
        m.hudTabs.Push(chip)
    end for
    m.hudTabsGroup.translation = [Int((1920 - x + 12) / 2), 100]
    m.hudFocus = "tabs"
    m.hudRow = hudInitialRow()
    m.hudTop = 0
    buildHudRows()
    m.hud.visible = true
    focusHud()
    if names[tabIndex] = "Subtitles" then Subs_onPaneShown()
end sub

sub closeHud()
    A11y_reset()
    m.hud.visible = false
    m.picker.visible = false
    m.focusSink.setFocus(true)
    skipSync()
end sub

sub focusHud()
    if m.hudFocus = "rows" and m.hudRows.Count() > 0 then
        if m.hudRow >= m.hudSpecs.Count() then hudScrollTo(m.hudSpecs.Count() - 1)
        applyHudRowFocus()
        m.focusSink.setFocus(true)
    else
        m.hudFocus = "tabs"
        applyHudRowFocus()
        if m.hudTabs.Count() > 0 then m.hudTabs[m.hudTab].setFocus(true)
    end if
end sub

sub selectHudTab(i as integer)
    if i < 0 or i >= m.hudTabs.Count() then return
    m.hudTab = i
    for j = 0 to m.hudTabs.Count() - 1
        m.hudTabs[j].selected = (j = i)
    end for
    m.hudTabs[i].setFocus(true)
    m.hudRow = hudInitialRow()
    m.hudTop = 0
    buildHudRows()
    tabNames = hudTabNames()
    if tabNames[i] = "Subtitles" then Subs_onPaneShown()
end sub

function currentAudioName() as string
    if useServerAudioList() then
        tracks = serverAudioTracks()
        applying = m.pendingAudioIndex
        if applying < 0 then applying = Replan_queuedAudioIndex()
        if applying >= 0 and applying < tracks.Count() then return TxF("{0} · Applying…", [Tracks_audioTitle(tracks[applying], applying)])
        idx = currentServerAudioIndex()
        if idx >= 0 then return Tracks_audioTitle(tracks[idx], idx)
    end if
    cur = m.video.audioTrack
    for each t in Arr_or(m.video.availableAudioTracks)
        if Str_orEmpty(t.Track) = Str_orEmpty(cur) then return audioTrackLabel(t)
    end for
    tracks = Arr_or(m.video.availableAudioTracks)
    if tracks.Count() > 0 then return audioTrackLabel(tracks[0])
    return Tx("Default")
end function

function audioTrackLabel(t as object) as string
    n = Str_orEmpty(t.Name)
    l = Str_orEmpty(t.Language)
    if n <> "" and l <> "" and LCase(n) <> LCase(l) then return n + " (" + l + ")"
    if n <> "" then return n
    if l <> "" then return l
    return Tx("Track")
end function

function currentSubtitleName() as string
    if m.pendingSubtitleTrackId <> "" then
        ' Chosen, but the player hasn't started yet (a remount or a fresh plan): "Label · Applying…".
        for each t in m.subtitleTracks
            if t.trackId = m.pendingSubtitleTrackId then return TxF("{0} · Applying…", [t.label])
        end for
    end if
    if m.subtitleIndex < 0 or m.subtitleIndex >= m.subtitleTracks.Count() then return Tx("Off")
    return m.subtitleTracks[m.subtitleIndex].label
end function

' ---------- Quality menu (PlaybackQualityMenu.kt; Silo Android #495, #613, #649) ----------

' The plan's Quality menu: Auto, then available_qualities in server order, each with its bitrate as
' secondary text. The source entry ("original" / preserves_source) that servers before the
' Original removal still list is dropped, because Auto is the way back to the source. A plan with
' no entries left gets no menu (and the HUD hides the Quality row).
function qualityMenu() as object
    out = []
    if m.plan = invalid then return out
    for each q in Arr_or(m.plan.available_qualities)
        if q <> invalid and Type(q) = "roAssociativeArray" then
            l = Str_orEmpty(q.label)
            if l <> "" and not PlaybackCaps_truthy(q.preserves_source) and LCase(l) <> "original" then
                name = Str_orEmpty(q.display_name).Trim()
                if name = "" then name = l
                out.Push({ id: l, name: name, bitrate: Settings_formatKbps(Int(Num_or(q.bitrate_kbps, 0))) })
            end if
        end if
    end for
    if out.Count() = 0 then return out
    ' A learned limit (buffering quality, Silo Android #636) held Auto down for this plan.
    autoName = Tx("Auto")
    if m.plan.bandwidth_limit <> invalid and Type(m.plan.bandwidth_limit) = "roAssociativeArray" then autoName = Tx("Auto · limited after buffering")
    out.Unshift({ id: "auto", name: autoName, bitrate: "" })
    return out
end function

' activePlaybackQualityId: the menu row the session's preference lights, or "" for none. Auto
' lights only for an "auto" preference (also "original" and its aliases). When the decision
' listed plan_active_quality_v1, the plan's active_quality names the row (none when it names
' none); older servers fall back to the inference: a picked rung lights its own row, and a
' resolution such as "1080p" lights nothing while the source plays unreduced under it, otherwise
' the delivered ladder class's Medium entry.
function activeQualityId(menu as object, preference as dynamic) as string
    if menu.Count() = 0 or m.plan = invalid then return ""
    norm = PlaybackCaps_videoQuality(preference)
    if m.plan.siku_reports_active_quality = true then
        id = "auto"
        if norm <> "auto" then
            id = Str_orEmpty(m.plan.active_quality)
            if id = "auto" then id = ""
        end if
        for each o in menu
            if o.id = id then return o.id
        end for
        return ""
    end if
    for each o in menu
        if LCase(o.id) = norm then return o.id
    end for
    aliasH = qualityPreferenceHeight(norm)
    if aliasH = 0 then return ""
    srcH = 0
    srcK = 0
    if m.plan.source <> invalid and Type(m.plan.source) = "roAssociativeArray" then
        srcH = Int(Num_or(m.plan.source.height, 0))
        srcK = Int(Num_or(m.plan.source.bitrate_kbps, 0))
    end if
    delW = 0
    delH = 0
    delK = 0
    r = m.plan.effective_recipe
    if r <> invalid and Type(r) = "roAssociativeArray" then
        delW = Int(Num_or(r.width, 0))
        delH = Int(Num_or(r.height, 0))
        delK = Int(Num_or(r.bitrate_kbps, 0))
    end if
    ' A shorter delivered frame shows a reduction even when the bitrate does not.
    reduced = (delK > 0 and srcK > 0 and delK < srcK) or (delH > 0 and srcH > 0 and delH < srcH)
    if srcH > 0 and not reduced and srcH <= aliasH then return ""
    classH = ladderClassHeight(delW, delH)
    if classH = 0 then classH = aliasH
    rung = classH.ToStr() + "p-medium"
    if classH = 480 then rung = "480p"
    if classH = 540 then rung = "" ' a low cap can choose the 540p class, which has no menu entry
    for each o in menu
        if o.id = rung then return o.id
    end for
    return ""
end function

function qualityPreferenceHeight(pref as string) as integer
    if pref = "2160p" or pref = "4k" or pref = "uhd" then return 2160
    if pref = "1080p" or pref = "fhd" then return 1080
    if pref = "720p" or pref = "hd" then return 720
    if pref = "480p" or pref = "sd" then return 480
    return 0
end function

' The server's ladder class for an encoded frame: the smallest box that holds it (1280x688 is
' 720p); larger than every box is 2160p; 0 when the height is unknown.
function ladderClassHeight(w as integer, h as integer) as integer
    if h <= 0 then return 0
    for each ladderBox in [[854, 480], [960, 540], [1280, 720], [1920, 1080], [3840, 2160]]
        if h <= ladderBox[1] and (w <= 0 or w <= ladderBox[0]) then return ladderBox[1]
    end for
    return 2160
end function

' The Quality row's value: the lit row's name, or with none lit (a saved resolution the source
' plays under) that resolution, such as "1080p".
function qualityLabel() as string
    menu = qualityMenu()
    active = activeQualityId(menu, m.qualityPref)
    for each o in menu
        if o.id = active and active <> "" then return o.name
    end for
    return Settings_resolutionLabel(PlaybackCaps_videoQuality(m.qualityPref))
end function

sub updateHudQualityLabel()
    tabNames = hudTabNames()
    if m.hud.visible and tabNames[m.hudTab] = "Video" then buildHudRows()
end sub

' Rows: [{id, label, value, actionable}]
function hudRowSpecs() as object
    names = hudTabNames()
    tabName = names[m.hudTab]
    rows = []
    if tabName = "Info" then
        rows.Push({ id: "np", label: Tx("Now Playing"), value: m.titleLabel.text, actionable: false })
        if m.epTag.text <> "" then rows.Push({ id: "ep", label: Tx("Episode"), value: m.epTag.text, actionable: false })
        ' TvPlayerHud HudInfoPane: the route, then the stream that actually plays (the plan's
        ' effective_recipe, labelled as Android does: "HEVC", "E-AC3", "Dolby Vision", "4K"), and
        ' the source file's own facts when they differ (a remux or transcode changed something).
        if m.plan <> invalid then
            route = PlaybackCaps_deliveryLabel(m.plan.delivery)
            if route <> "" then rows.Push({ id: "route", label: Tx("Stream"), value: route, actionable: false })
            r = m.plan.effective_recipe
            if r <> invalid then
                video = Str_joinDots([PlaybackCaps_videoCodecLabel(r.video_codec), PlaybackCaps_resolutionLabel(r.width, r.height), effectiveRangeLabel()])
                if video <> "" then rows.Push({ id: "video", label: Tx("Video"), value: video, actionable: false })
                audio = Str_joinDots([PlaybackCaps_audioCodecLabel(r.audio_codec), PlaybackCaps_channelsLabel(r.audio_channels, r.audio_layout)], " ")
                if audio <> "" then rows.Push({ id: "audio_info", label: Tx("Audio"), value: audio, actionable: false })
            end if
        end if
        src = sourceFactsLabel()
        if src <> "" then rows.Push({ id: "file", label: Tx("Source file"), value: src, actionable: false })
    else if tabName = "Video" then
        ' HudVideoPane: Quality, HDR, Dolby Vision (both as on Android TV's Playback column), the
        ' auto toggles, and the dynamic range the plan promises.
        ' The quality menu exists whenever the plan lists a rung: even a single one shows Auto + it.
        if qualityMenu().Count() > 0 then rows.Push({ id: "quality", label: Tx("Quality"), value: qualityLabel(), actionable: true })
        if displayHasHdr() then rows.Push({ id: "hdr", label: Tx("HDR"), value: onOffLabel(Settings_hdrEnabled()), actionable: true })
        if displayHasDolbyVision() then rows.Push({ id: "dolbyvision", label: Tx("Dolby Vision"), value: onOffLabel(Settings_dolbyVision()), actionable: true })
        rows.Push({ id: "autoplay", label: Tx("Auto-play next"), value: onOffLabel(autoPlayNext()), actionable: true })
        range = effectiveRangeLabel()
        if range <> "" then
            srcRange = ""
            if m.plan <> invalid and m.plan.source <> invalid then srcRange = PlaybackCaps_rangeLabel(m.plan.source.dynamic_range)
            if srcRange <> "" and srcRange <> range then range = TxF("{0} (file: {1})", [range, srcRange])
            rows.Push({ id: "range", label: Tx("Dynamic range"), value: range, actionable: false })
        end if
    else if tabName = "Audio" then
        rows.Push({ id: "audio", label: Tx("Track"), value: currentAudioName(), actionable: true })
        if m.plan <> invalid and m.plan.effective_recipe <> invalid then
            r = m.plan.effective_recipe
            codec = PlaybackCaps_audioCodecLabel(r.audio_codec)
            if codec <> "" then rows.Push({ id: "acodec", label: Tx("Codec"), value: codec, actionable: false })
            ch = PlaybackCaps_channelsLabel(r.audio_channels, r.audio_layout)
            if ch <> "" then rows.Push({ id: "ach", label: Tx("Channels"), value: ch, actionable: false })
            if m.plan.claims <> invalid and m.plan.claims.audio <> invalid and m.plan.claims.audio.passthrough = true then rows.Push({ id: "apass", label: Tx("Output"), value: Tx("Passthrough"), actionable: false })
        end if
    else if tabName = "Subtitles" then
        rows.Push({ id: "subtitle", label: Tx("Track"), value: currentSubtitleName(), actionable: true })
        if m.subtitleTracks.Count() = 0 then rows.Push({ id: "nosub", label: Tx("No text subtitles for this stream"), value: "", actionable: false })
        ' Delay, Timing (Sync to audio / Reset timing), Search subtitles, Translate with AI.
        Subs_appendHudRows(rows)
    else if tabName = "Chapters" then
        for i = 0 to m.chapters.Count() - 1
            ch = m.chapters[i]
            t = Str_orEmpty(ch.title)
            if t = "" then t = TxF("Chapter {0}", [i + 1])
            rows.Push({ id: "chapter:" + i.ToStr(), label: t, value: Time_clock(Content_num(ch.start_seconds)), actionable: true })
        end for
        if rows.Count() = 0 then rows.Push({ id: "noch", label: Tx("No chapters in this title"), value: "", actionable: false })
    end if
    return rows
end function

function onOffLabel(v as boolean) as string
    if v then return Tx("On")
    return Tx("Off")
end function

' The dynamic range the plan promises ("Dolby Vision", "HDR10", "SDR"), from the validated video
' claims first (what the server will really output), then the recipe's dynamic_range.
function effectiveRangeLabel() as string
    if m.plan = invalid then return ""
    if m.plan.claims <> invalid and m.plan.claims.video <> invalid then
        c = m.plan.claims.video
        if c.dolby_vision = true then return "Dolby Vision"
        if c.hdr10_plus = true then return "HDR10+"
        if c.hdr10 = true then return "HDR10"
        if c.hlg = true then return "HLG"
    end if
    if m.plan.effective_recipe <> invalid then return PlaybackCaps_rangeLabel(m.plan.effective_recipe.dynamic_range)
    return ""
end function

' "HEVC · 4K · Dolby Vision · E-AC3 5.1 · MKV" for the file itself: the plan's source facts,
' else the watch detail's version row.
function sourceFactsLabel() as string
    if m.plan <> invalid and m.plan.source <> invalid and Type(m.plan.source) = "roAssociativeArray" then
        s = m.plan.source
        range = PlaybackCaps_rangeLabel(s.dynamic_range)
        if range = "Dolby Vision" and s.dolby_vision_profile <> invalid then range = range + " P" + PlaybackCaps_str(s.dolby_vision_profile)
        audio = Str_joinDots([PlaybackCaps_audioCodecLabel(s.audio_codec), PlaybackCaps_channelsLabel(s.audio_channels, s.audio_layout)], " ")
        out = Str_joinDots([PlaybackCaps_videoCodecLabel(s.video_codec), PlaybackCaps_resolutionLabel(s.width, s.height), range, audio, UCase(Str_orEmpty(s.container))])
        if out <> "" then return out
    end if
    if m.version = invalid then return ""
    hdr = ""
    if m.version.hdr = true then hdr = "HDR"
    return Str_joinDots([PlaybackCaps_videoCodecLabel(m.version.codec_video), Str_orEmpty(m.version.resolution), hdr, PlaybackCaps_audioCodecLabel(m.version.codec_audio), UCase(Str_orEmpty(m.version.container))])
end function

function displayHasHdr() as boolean
    p = PlaybackCaps_probe()
    return p.display.hdr10 or p.display.hdr10Plus or p.display.hlg or p.display.dolbyVision or Settings_forceHdrPassthrough()
end function

function displayHasDolbyVision() as boolean
    return PlaybackCaps_probe().display.dolbyVision
end function

sub buildHudRows()
    m.hudRowsGroup.removeChildrenIndex(m.hudRowsGroup.getChildCount(), 0)
    m.hudRows = []
    specs = hudRowSpecs()
    m.hudSpecs = specs
    rowW = 1440 - 80
    rowH = 68
    y = 0
    maxRows = hudMaxRows()
    total = specs.Count()
    ' The focused row stays in the window; a pane longer than it scrolls (Chapters, Subtitles).
    if m.hudRow >= total then m.hudRow = total - 1
    if m.hudRow < 0 then m.hudRow = 0
    if m.hudTop > total - maxRows then m.hudTop = total - maxRows
    if m.hudTop < 0 then m.hudTop = 0
    if m.hudRow < m.hudTop then m.hudTop = m.hudRow
    if m.hudRow >= m.hudTop + maxRows then m.hudTop = m.hudRow - maxRows + 1
    n = total - m.hudTop
    if n > maxRows then n = maxRows
    for i = 0 to n - 1
        spec = specs[m.hudTop + i]
        row = m.hudRowsGroup.createChild("Group")
        row.translation = [0, y]
        bg = row.createChild("Poster")
        bg.id = "bg"
        bg.uri = "pkg:/images/ui/r14.9.png"
        bg.width = rowW
        bg.height = rowH
        bg.blendColor = "0xEDEDEDFF"
        bg.visible = false
        lbl = row.createChild("Label")
        lbl.id = "label"
        lbl.text = spec.label
        lbl.translation = [24, 0]
        lbl.width = 560
        lbl.height = rowH
        lbl.vertAlign = "center"
        lbl.color = "0xEDEDEDFF"
        lf = CreateObject("roSGNode", "Font")
        lf.uri = "pkg:/fonts/Inter-medium.otf"
        lf.size = 27
        if spec.muted = true then
            ' A detail line under a row (the Timing row's progress, result or note): full width, quieter.
            lbl.width = rowW - 48
            lbl.color = "0xEDEDED8C"
            if not Str_isEmpty(spec.color) then lbl.color = spec.color
            lf.uri = "pkg:/fonts/Inter-regular.otf"
            lf.size = 23
        end if
        lbl.font = lf
        val = row.createChild("Label")
        val.id = "value"
        val.text = spec.value
        val.translation = [600, 0]
        val.width = rowW - 600 - 24 - 48
        val.height = rowH
        val.vertAlign = "center"
        val.horizAlign = "right"
        val.color = "0xEDEDEDBF"
        vf = CreateObject("roSGNode", "Font")
        vf.uri = "pkg:/fonts/Inter-regular.otf"
        vf.size = 27
        val.font = vf
        chev = row.createChild("Poster")
        chev.id = "chevron"
        chev.uri = "pkg:/images/icons/chevron_right.png"
        chev.width = 36
        chev.height = 36
        chev.translation = [rowW - 24 - 36, (rowH - 36) / 2]
        chev.blendColor = "0xEDEDED9E"
        chev.visible = spec.actionable = true
        m.hudRows.Push(row)
        y = y + rowH + 4
    end for
    if total > maxRows then
        ' Where the window is: "9–16 of 24".
        more = m.hudRowsGroup.createChild("Label")
        more.text = TxF("{0}–{1} of {2}", [m.hudTop + 1, m.hudTop + n, total])
        more.translation = [24, y + 4]
        more.width = rowW - 48
        more.height = 40
        more.horizAlign = "right"
        more.vertAlign = "center"
        more.color = "0xEDEDED8C"
        mf = CreateObject("roSGNode", "Font")
        mf.uri = "pkg:/fonts/Inter-regular.otf"
        mf.size = 23
        more.font = mf
        y = y + 48
    end if
    h = y + 80
    if h < 312 then h = 312
    m.hudBg.height = h
    m.hudRing.height = h
    applyHudRowFocus()
end sub

function hudMaxRows() as integer
    return 8
end function

' The row a pane opens on: the chapter playing in Chapters, else the first.
function hudInitialRow() as integer
    names = hudTabNames()
    if m.hudTab < 0 or m.hudTab >= names.Count() or names[m.hudTab] <> "Chapters" then return 0
    cur = 0
    for i = 0 to m.chapters.Count() - 1
        if Content_num(m.chapters[i].start_seconds) <= m.position + 0.5 then cur = i
    end for
    return cur
end function

' Moves the focus to row `row` of the pane, scrolling the window when it leaves it.
sub hudScrollTo(row as integer)
    if m.hudSpecs = invalid then return
    if row >= m.hudSpecs.Count() then row = m.hudSpecs.Count() - 1
    if row < 0 then row = 0
    m.hudRow = row
    if row < m.hudTop or row >= m.hudTop + hudMaxRows() then
        buildHudRows()
    else
        applyHudRowFocus()
    end if
end sub

sub applyHudRowFocus()
    for i = 0 to m.hudRows.Count() - 1
        row = m.hudRows[i]
        f = (m.hudFocus = "rows" and m.hudTop + i = m.hudRow)
        Node_find(row, "bg").visible = f
        if f then
            Node_find(row, "label").color = "0x000000FF"
            Node_find(row, "value").color = "0x000000CC"
            Node_find(row, "chevron").blendColor = "0x000000FF"
        else
            Node_find(row, "label").color = "0xEDEDEDFF"
            Node_find(row, "value").color = "0xEDEDEDBF"
            Node_find(row, "chevron").blendColor = "0xEDEDED9E"
        end if
    end for
    hudAnnounce()
end sub

' Screen reader for the panel: the focused tab ("Audio, tab, 3 of 4") or row ("Quality, Auto,
' button, 1 of 4"; information rows are "text"). Silent while the panel is hidden.
sub hudAnnounce()
    if not m.hud.visible then return
    if m.hudFocus = "rows" then
        if m.hudSpecs = invalid or m.hudRow < 0 or m.hudRow >= m.hudSpecs.Count() then return
        spec = m.hudSpecs[m.hudRow]
        role = "text"
        if A11y_isTrue(spec.actionable) then role = "button"
        ' The position among all of the pane's rows, not the window's.
        A11y_say("hud:row:" + m.hudTab.ToStr() + ":" + Str_orEmpty(spec.id), A11y_join([spec.label, spec.value]), role, m.hudRow, m.hudSpecs.Count(), m.hud)
    else
        names = hudTabNames()
        if m.hudTab < 0 or m.hudTab >= names.Count() then return
        A11y_say("hud:tab:" + m.hudTab.ToStr(), hudTabLabel(names[m.hudTab]), "tab", m.hudTab, names.Count(), m.hud)
    end if
end sub

sub activateHudRow()
    if m.hudSpecs = invalid or m.hudRow >= m.hudSpecs.Count() then return
    spec = m.hudSpecs[m.hudRow]
    id = Str_orEmpty(spec.id)
    if id = "audio" then
        openPicker("audio")
    else if id = "subtitle" then
        openPicker("subtitle")
    else if id = "quality" then
        openPicker("quality")
    else if id = "autoplay" then
        ' Settings_autoPlayNext reads the server's playback.auto_play_next first, so the toggle writes
        ' it there (profile_device, as Settings does); the device pref is kept as the fallback.
        v = not autoPlayNext()
        p = AA_copy(m.global.prefs)
        p.autoPlayNext = v
        Prefs_save(p)
        Settings_setLocal("playback.auto_play_next", "profile_device", v)
        Settings_put("playback.auto_play_next", "profile_device", v, "onHudSettingWritten")
        buildHudRows()
    else if id = "hdr" then
        toggleOutputSetting("player.hdr_enabled", not Settings_hdrEnabled())
    else if id = "dolbyvision" then
        toggleOutputSetting("player.dolby_vision_enabled", not Settings_dolbyVision())
    else if Subs_activateHudRow(id) then
        ' Handled by the subtitle suite.
    else if Left(id, 8) = "chapter:" then
        idx = Int(Val(Mid(id, 9)))
        if idx >= 0 and idx < m.chapters.Count() then
            viewerInteracted()
            seekToSource(Content_num(m.chapters[idx].start_seconds))
            closeHud()
        end if
    end if
end sub

' ---------- Pickers ----------

sub openPicker(kind as string)
    A11y_reset()   ' the picker speaks for itself (DetailMoreMenu)
    m.pickerKind = kind
    acts = []
    m.hudChoices = []
    if kind = "audio" then
        if useServerAudioList() then
            tracks = serverAudioTracks()
            cur = currentServerAudioIndex()
            for i = 0 to tracks.Count() - 1
                acts.Push({ id: "srv:" + i.ToStr(), label: Tracks_audioTitle(tracks[i], i), detail: Tracks_audioDetail(tracks[i]), checked: i = cur })
            end for
        else
            tracks = Arr_or(m.video.availableAudioTracks)
            cur = Str_orEmpty(m.video.audioTrack)
            for i = 0 to tracks.Count() - 1
                t = tracks[i]
                acts.Push({ id: i.ToStr(), label: audioTrackLabel(t), checked: Str_orEmpty(t.Track) = cur or (cur = "" and i = 0) })
            end for
        end if
        if acts.Count() = 0 then acts.Push({ id: "-1", label: Tx("Default"), checked: true })
        m.picker.title = Tx("Audio")
    else if kind = "subtitle" then
        acts.Push({ id: "-1", label: Tx("Off"), checked: m.subtitleIndex < 0 })
        for i = 0 to m.subtitleTracks.Count() - 1
            ' The detail line: where the track comes from (an embedded and an external track of one
            ' language otherwise read the same), then its sync status ("Syncing… 40%", "Synced +2.3 s").
            acts.Push({ id: i.ToStr(), label: m.subtitleTracks[i].label, checked: i = m.subtitleIndex, detail: Str_joinDots([Subs_sourceLabel(m.subtitleTracks[i]), Subs_trackStatus(m.subtitleTracks[i])]) })
        end for
        ' The file's other subtitle tracks, so the viewer sees they exist and why they are not offered:
        ' image formats (PGS, VobSub) and styled ASS have no Roku renderer, and a track the server
        ' cannot show at all (Silo Android #776) reads "Unsupported format".
        inv = m.subs.subtitleInventory
        offered = {}
        for each st in m.subtitleTracks
            offered[st.trackId] = true
        end for
        for i = 0 to inv.Count() - 1
            t = inv[i]
            if t <> invalid and Type(t) = "roAssociativeArray" and not offered.DoesExist(Str_orEmpty(t.track_id)) then
                detail = Tx("Image or styled format: Roku can't show it")
                if Tracks_subtitleUnplayable(t) then detail = Tx("Unsupported format")
                acts.Push({ id: "na:" + i.ToStr(), label: Subs_inventoryLabel(t), detail: detail, checked: false })
            end if
        end for
        m.picker.title = Tx("Subtitles")
    else if kind = "quality" then
        ' Auto first, then the server's entries in its order with their bitrate, the delivered row checked.
        menu = qualityMenu()
        active = activeQualityId(menu, m.qualityPref)
        for each o in menu
            acts.Push({ id: o.id, label: o.name, trailing: o.bitrate, checked: active <> "" and o.id = active })
        end for
        m.picker.title = Tx("Quality")
    end if
    m.picker.actions = acts
    m.picker.visible = true
    m.picker.setFocus(true)
    m.hideTimer.control = "stop"
end sub

sub onPickerDismissed()
    m.picker.visible = false
    afterPicker()
end sub

sub afterPicker()
    A11y_reset()   ' the panel row that opened the picker speaks again
    if m.hud.visible then
        buildHudRows()
        focusHud()
    else if m.controls.visible then
        focusControls()
        rearmHide()
    else
        m.focusSink.setFocus(true)
    end if
end sub

sub onPickerChosen()
    id = m.picker.chosen
    m.picker.visible = false
    kind = m.pickerKind
    if kind = "audio" then
        if Left(id, 4) = "srv:" then
            requestAudioTrackChange(Int(Val(Mid(id, 5))))
        else
            idx = Int(Val(id))
            tracks = Arr_or(m.video.availableAudioTracks)
            if idx >= 0 and idx < tracks.Count() then
                m.video.audioTrack = tracks[idx].Track
                ' A direct-played file lists its tracks in catalog order (applyPlannedAudioTrack).
                saveDirectAudio(tracks, idx)
            end if
        end if
    else if kind = "subtitle" then
        if Left(id, 3) = "na:" then
            naIdx = Int(Val(Mid(id, 4)))
            inv = m.subs.subtitleInventory
            if naIdx >= 0 and naIdx < inv.Count() and Tracks_subtitleUnplayable(inv[naIdx]) then
                m.global.toast = Tx("This subtitle track's format isn't supported, so it can't be shown.")
            else
                m.global.toast = Tx("Roku can't display image-based or styled subtitles (PGS, VobSub, ASS). A text version (SRT) would work.")
            end if
        else
            AiLive_onUserSubtitle()
            setSubtitle(Int(Val(id)))
            rememberSubtitlePick()
        end if
    else if kind = "quality" then
        if id <> PlaybackCaps_videoQuality(m.qualityPref) then requestQualityChange(id)
    else if kind = "subtiming" then
        Subs_timingChosen(id)
    end if
    afterPicker()
end sub

' The viewer picked a subtitle (or Off) in the player: it applies to the whole series (or the
' movie) and the profile's other devices, and to the next episode played here. Automatic
' choices, remounts and forced Offs never come through here.
sub rememberSubtitlePick()
    if m.seriesKey = "" then return
    if m.subtitleIndex < 0 or m.subtitleIndex >= m.subtitleTracks.Count() then
        m.carriedSubtitle = { key: m.seriesKey, off: true }
        SeriesChoice_saveSubtitle(m.seriesKey, SeriesChoice_subtitleOff())
        SeriesChoice_notePlayerSave("subtitle", m.seriesKey)
        Diag_log("[siku-playback] player pick remembered kind=subtitle track=off")
        return
    end if
    body = SeriesChoice_subtitleFromPlayer(m.subtitleTracks[m.subtitleIndex])
    m.carriedSubtitle = { key: m.seriesKey, off: false, signature: body.track_signature }
    SeriesChoice_saveSubtitle(m.seriesKey, body)
    SeriesChoice_notePlayerSave("subtitle", m.seriesKey)
    Diag_log("[siku-playback] player pick remembered kind=subtitle track=" + Str_orEmpty(body.subtitle_track_index))
end sub

sub saveSeriesAudio(body as object)
    if m.seriesKey = "" then return
    SeriesChoice_saveAudio(m.seriesKey, body)
    SeriesChoice_notePlayerSave("audio", m.seriesKey)
    Diag_log("[siku-playback] player pick remembered kind=audio track=" + Str_orEmpty(body.audio_track_index))
end sub

' A track picked on a direct-played file (the Video node switched it): remembered by the catalog
' track it is, never by position alone (SeriesChoice_directAudioOrdinal).
sub saveDirectAudio(rokuTracks as object, idx as integer)
    catalog = serverAudioTracks()
    o = SeriesChoice_directAudioOrdinal(catalog, rokuTracks, idx)
    if o < 0 then
        Diag_log("[siku-playback] player pick not remembered kind=audio: the Roku lists " + rokuTracks.Count().ToStr() + " track(s), the file " + catalog.Count().ToStr() + ", or the languages differ")
        return
    end if
    saveSeriesAudio(SeriesChoice_audioFromCatalog(catalog[o], o))
end sub

sub setSubtitle(idx as integer)
    idx = AiLive_filterSubtitle(idx)
    if idx < 0 or idx >= m.subtitleTracks.Count() then
        m.subtitleIndex = -1
        m.video.subtitleTrack = ""
        m.video.globalCaptionMode = "Off"
    else
        m.subtitleIndex = idx
        m.video.globalCaptionMode = "On"
        if not Str_isEmpty(m.subtitleTracks[idx].native) then
            m.renditionWanted = false
            m.renditionTimerArmed = false
            m.renditionTimer.control = "stop"
            Subs_selectNative(idx)
        else if Str_isEmpty(m.subtitleTracks[idx].rendition) then
            m.renditionWanted = false
            m.renditionTimerArmed = false
            m.renditionTimer.control = "stop"
            Subs_selectSidecar(idx)
        else
            m.renditionWanted = true
            selectRendition()
        end if
    end if
    if idx < 0 then
        m.subsCheck = invalid
        m.renditionWanted = false
        m.renditionTimerArmed = false
        m.renditionTimer.control = "stop"
    end if
end sub

' ---------- HLS subtitle rendition (Silo Android #611) ----------

' Selects the plan's WebVTT rendition among the Video node's in-manifest tracks, or waits for it to
' be listed (renditionTimer bounds the wait; then the server is asked for the sidecar plan).
sub selectRendition()
    if not m.renditionWanted or m.subtitleIndex < 0 or m.subtitleIndex >= m.subtitleTracks.Count() then return
    t = m.subtitleTracks[m.subtitleIndex]
    by = "name"
    if PlaybackCaps_truthy(t.allRend) then
        found = findAllRendition(t)
        name = found.name
        by = found.by
    else
        name = findRenditionTrack(t)
    end if
    if name <> "" then
        m.renditionWanted = false
        m.renditionTimerArmed = false
        m.renditionTimer.control = "stop"
        t.streamName = name
        m.video.subtitleTrack = name
        Diag_log("[siku-playback] hls subtitle rendition " + t.renditionGroup + ":" + t.rendition + " selected as " + name + " (by=" + by + ")")
        ' Checked once the content settles, as a sidecar is (an every-track stream may open on
        ' another rendition of Roku's own).
        if PlaybackCaps_truthy(t.allRend) then Subs_armCheck(m.subtitleIndex, "switch")
        return
    end if
    if m.video.state = "playing" and not m.renditionTimerArmed then
        m.renditionTimerArmed = true
        m.renditionTimer.control = "start"
    end if
end sub

' The Video node's TrackName for the rendition named NAME: the one in-manifest track whose
' Description is NAME, else the only in-manifest text track; "" when none or ambiguous. Sidecars
' (our own URLs) and closed captions (eia608/708) never match; language never identifies it, the
' rendition declares none.
function findRenditionTrack(t as object) as string
    ours = {}
    for each st in m.subtitleTracks
        if not Str_isEmpty(st.url) then ours[st.url] = true
    end for
    exact = []
    others = []
    for each a in Arr_or(m.video.availableSubtitleTracks)
        if a <> invalid and Type(a) = "roAssociativeArray" then
            tn = Str_orEmpty(a.TrackName)
            ltn = LCase(tn)
            ' Roku may list a sidecar under a name that contains its URL (Subs_trackIndexOf).
            if tn <> "" and not ours.DoesExist(tn) and Subs_trackIndexOf(m.subtitleTracks, tn) < 0 and Left(ltn, 6) <> "eia608" and Left(ltn, 6) <> "eia708" then
                if Str_orEmpty(a.Description).Trim() = t.rendition then exact.Push(tn) else others.Push(tn)
            end if
        end if
    end for
    if exact.Count() = 1 then return exact[0]
    if exact.Count() = 0 and others.Count() = 1 then return others[0]
    return ""
end function

' The TrackName Roku lists an every-track rendition under ({ name, by }, Subs_renditionName): by its
' NAME, else by Roku's DEFAULT-first number in the row's language. A number whose language another
' rendition shares is trusted only for the stream's DEFAULT (webvtt/1, the track it opened on).
function findAllRendition(t as object) as object
    names = {}
    langs = {}
    for each st in m.subtitleTracks
        if PlaybackCaps_truthy(st.allRend) then
            names[st.rendition] = true
            k = Subs_autoLangKey(st.language)
            if k <> "" then
                if langs.DoesExist(k) then langs[k] = langs[k] + 1 else langs[k] = 1
            end if
        end if
    end for
    key = Subs_autoLangKey(t.language)
    shared = key <> "" and langs.DoesExist(key) and langs[key] > 1
    place = Subs_rokuPlace(Int(Num_or(t.renditionIndex, 0)), PlaybackCaps_defaultRenditionIndex(m.plan))
    found = Subs_renditionName(m.video.availableSubtitleTracks, t.rendition, place, t.language, names, shared)
    if found.by = "ambiguous" and place <> 1 then return { name: "", by: "ambiguous" }
    return found
end function

sub onAvailableSubtitles()
    if m.renditionWanted then selectRendition()
end sub

sub onRenditionTimeout()
    if not m.renditionWanted or m.closing then return
    ' A rendition the stream lists but Roku names neither way, picked locally (not the plan's own):
    ' the every-track renditions are given up for this playback and the rows mount as sidecars.
    if m.subtitleIndex >= 0 and m.subtitleIndex < m.subtitleTracks.Count() then
        t = m.subtitleTracks[m.subtitleIndex]
        if PlaybackCaps_truthy(t.allRend) and m.plan <> invalid and m.plan.subtitle <> invalid and t.trackId <> Str_orEmpty(m.plan.subtitle.track_id) and not m.renditionSidecars then
            m.renditionWanted = false
            m.renditionTimerArmed = false
            m.renditionSidecars = true
            Diag_log("[siku-playback] hls subtitle rendition " + t.renditionGroup + ":" + t.rendition + " not named by roku; using the server's sidecars at the position")
            logListedSubtitles()
            remountSubtitles()
            return
        end if
    end if
    failHlsRendition()
end sub

' The Roku never listed the rendition: ask once for the plan without it (failure_recovery,
' subtitle_hls_rendition_failed), which keeps the video and brings the track back as a sidecar.
sub failHlsRendition()
    m.renditionWanted = false
    m.renditionTimerArmed = false
    m.renditionTimer.control = "stop"
    Diag_log("[siku-playback] hls subtitle rendition not found; listed=" + listedSubtitlesForLog())
    if m.renditionRecoveryTried or m.plan = invalid or m.sessionId = "" then
        m.global.toast = Tx("Couldn't show these subtitles")
        return
    end if
    m.renditionRecoveryTried = true
    sendReplan("failure_recovery", "subtitle", { classification: "subtitle_hls_rendition_failed", message: "The Roku Video node did not list the stream's WebVTT subtitle rendition" })
end sub

' Roku's subtitle listing as it may be printed: TrackName|Description|Language per track.
function listedSubtitlesForLog() as string
    listed = []
    for each a in Arr_or(m.video.availableSubtitleTracks)
        if a <> invalid and Type(a) = "roAssociativeArray" then
            ' A sidecar's TrackName is its URL (with a token= fallback): never printed.
            tn = Str_orEmpty(a.TrackName)
            if Instr(1, tn, "://") > 0 or Instr(1, LCase(tn), "token") > 0 then tn = "(sidecar url)"
            listed.Push(tn + "|" + Str_orEmpty(a.Description) + "|" + Str_orEmpty(a.Language))
        end if
    end for
    return PlaybackCaps_join(listed, ";")
end function

sub logListedSubtitles()
    Diag_log("[siku-playback] subtitle listing: " + listedSubtitlesForLog())
end sub

'' The cap a Quality menu rung carries (Silo Android #1208): its bitrate_kbps in the plan's
' available_qualities, for this file; invalid for Auto or a rung without a bitrate.
function pickedRungCap(label as string) as dynamic
    if m.plan = invalid or PlaybackCaps_videoQuality(label) = "auto" then return invalid
    for each q in Arr_or(m.plan.available_qualities)
        if q <> invalid and Type(q) = "roAssociativeArray" and Str_orEmpty(q.label) = label then
            kbps = Int(Num_or(q.bitrate_kbps, 0))
            if kbps < 100 then return invalid
            return { label: PlaybackCaps_videoQuality(label), kbps: kbps, fileId: m.fileId }
        end if
    end for
    return invalid
end function

' Quality change: replan and hand the new plan to the player at the current position.
sub requestQualityChange(label as string)
    if m.plan = invalid or m.sessionId = "" then return
    if Replan_busy() then
        ' One replan at a time: this pick follows when the one in flight has landed.
        Replan_queue({ slot: "quality", label: label })
        return
    end if
    m.prevQualityPref = m.qualityPref
    m.prevPickedCap = m.pickedCap
    m.qualityPref = label
    m.pickedCap = pickedRungCap(label)
    if m.pickedCap <> invalid then Diag_log(Diag_join(["[siku-playback] quality pick ", label, " sends its own cap ", m.pickedCap.kbps, " kbps"]))
    Bufq_onQualityPickSent()
    sendReplan("quality_change", "quality")
end sub

' HUD "HDR" / "Dolby Vision" toggles (TvPlayerViewModel.onSetHdrEnabled / onSetDolbyVisionEnabled):
' write the profile_device setting, then replan in place as an output change when the file is
' HDR, so the viewer sees the layer they just chose. An SDR file has nothing to re-plan.
sub toggleOutputSetting(key as string, value as boolean)
    Settings_setLocal(key, "profile_device", value)
    Settings_put(key, "profile_device", value, "onHudSettingWritten")
    buildHudRows()
    if m.plan = invalid or m.sessionId = "" then return
    srcRange = ""
    if m.plan.source <> invalid then srcRange = LCase(Str_orEmpty(m.plan.source.dynamic_range))
    if srcRange = "" and m.plan.effective_recipe <> invalid then srcRange = LCase(Str_orEmpty(m.plan.effective_recipe.dynamic_range))
    if srcRange = "" or srcRange = "sdr" then return
    sendReplan("output_change", "output")
end sub

sub onHudSettingWritten(event as object)
    resp = Api_result(event)
    if not resp.ok then m.global.toast = TxF("Couldn't save the setting: {0}", [Api_errorText(resp)])
end sub

' POST /playback/{session}/replan at the current position; onReplan swaps the plan in.
' extra: request fields to add (the buffering-quality estimate); lowering: the buffering
' controller's replan output when it asked for this one (the kept-estimate rule needs it).
sub sendReplan(operation as string, kind as string, failure = invalid as dynamic, selectedOverride = invalid as dynamic, extra = invalid as dynamic, lowering = invalid as dynamic)
    inst = installationId()
    if inst = "" or m.plan = invalid or m.sessionId = "" then
        replanNotSent(kind)
        return
    end if
    ' One replan at a time (PlayerReplanFence.brs). The recovery ladder and the reconnect have their
    ' own waits (m.rec.inFlight, the reconnect timer) and are never queued; a viewer's quality or
    ' audio pick and the buffering controller are fenced before they change any state.
    if Replan_busy() and kind <> "native" and kind <> "reconnect" then
        planId = ""
        if kind = "subtitle" or kind = "recovery" then planId = Replan_planId()
        Replan_queue({ slot: kind, operation: operation, kind: kind, failure: failure, planId: planId })
        return
    end if
    selected = {}
    if m.plan.selected_tracks <> invalid then selected = m.plan.selected_tracks
    if selectedOverride <> invalid then selected = selectedOverride
    ' A viewer's own change (track, quality, output) starts a new route choice on the server, so a
    ' remux_hls answer to it gets one more recovery attempt.
    if kind <> "reconnect" and (operation = "track_change" or operation = "quality_change" or operation = "output_change") then m.remuxRecoveryTried = false
    body = PlaybackCaps_replanBody(inst, m.attemptId, m.plan, operation, m.qualityPref, m.position, selected, failure)
    if extra <> invalid then body.Append(extra)
    Bufq_decorateBody(body, lowering)
    Recovery_decorateReplan(body, operation)
    if kind = "reconnect" then
        ' A reconnect after a dropped connection: nothing failed, so nothing is excluded
        ' (silo-roku intentFields; device-proven in its hardware run 15).
        body.attempted_plan_keys = []
        body.attempt_count = 1
    end if
    m.lastRequestBody = body
    m.replanKind = kind
    m.replanPending = true
    m.replanSeq = m.replanSeq + 1
    setBuffering(true)
    ' The answer is read with this request's own kind and state, never with a later request's.
    ctx = { attemptId: m.attemptId, sessionId: m.sessionId, seq: m.replanSeq, kind: kind, audioIndex: -1 }
    if (kind = "quality" or kind = "bq") and m.prevQualityPref <> invalid then ctx.prevQuality = m.prevQualityPref
    if kind = "quality" then ctx.prevPicked = { cap: m.prevPickedCap }
    if kind = "audio" then ctx.audioIndex = m.pendingAudioIndex
    Api_send("POST", "/api/v2/playback/" + Str_urlEncode(m.sessionId) + "/replan", body, "onReplan", ctx)
end sub

' A replan that could not be sent (no installation id or session): undo what the caller set up
' for it, as a refused answer would (the quality pick, the buffering controller's pending pick,
' the audio row's "Applying…").
sub replanNotSent(kind as string)
    Diag_log("[siku-playback] replan not sent kind=" + kind + ": no installation or session")
    if (kind = "quality" or kind = "bq") and m.prevQualityPref <> invalid then m.qualityPref = m.prevQualityPref
    if kind = "quality" then m.pickedCap = m.prevPickedCap
    Bufq_onReplanFailed(kind)
    m.pendingAudioIndex = -1
    if m.hud.visible then buildHudRows()
end sub

sub onReplan(event as object)
    takeReplan(Api_result(event))
    ' The next queued intent (or a seek that waited) goes out once this answer is handled.
    Replan_drain()
end sub

sub takeReplan(resp as object)
    if m.closing then return
    ' An answer for an earlier attempt or session (the next episode started meanwhile) is stale:
    ' the bookkeeping below belongs to the current one. So is one a newer replan replaced.
    stale = ReplanFence_stale(resp.context, m.attemptId, m.sessionId, m.replanSeq)
    if stale = "attempt" then
        Diag_log("[siku-playback] replan answer dropped: it belongs to an earlier attempt or session")
        return
    end if
    if stale = "seq" then
        Diag_log("[siku-playback] replan answer dropped: a newer replan was sent (seq=" + Str_orEmpty(resp.context.seq) + " current=" + m.replanSeq.ToStr() + ")")
        return
    end if
    ctx = resp.context
    kind = Str_orEmpty(ctx.kind)
    if kind = "" then kind = m.replanKind
    m.replanKind = kind
    prevQuality = ctx.prevQuality
    audioIndex = Int(Num_or(ctx.audioIndex, -1))
    m.replanPending = false
    Recovery_onReplanAnswered()
    if isSessionEndedByServer(resp) then
        setBuffering(false)
        leaveServerEndedSession(resp, "replan_" + kind)
        return
    end if
    failText = Tx("Couldn't change the quality")
    if kind = "output" then failText = Tx("Couldn't change the video output")
    if kind = "audio" then failText = Tx("Couldn't change the audio track")
    if kind = "subtitle" then failText = Tx("Couldn't show these subtitles")
    if kind = "recovery" then failText = Tx("No sound expected: the server has no other way to stream this file to a Roku")
    if kind = "bq" then failText = "" ' the buffering controller's own lowering: it re-arms by itself
    if kind = "reconnect" then failText = ""
    if not resp.ok or resp.data = invalid or resp.data.outcome <> "playable" or resp.data.playback_plan = invalid then
        if Recovery_takeFailedReplan(resp) then return
        setBuffering(false)
        if failText <> "" then m.global.toast = failText
        if m.plan <> invalid and (kind = "quality" or kind = "bq") and prevQuality <> invalid then m.qualityPref = prevQuality
        if kind = "quality" and Type(ctx.prevPicked) = "roAssociativeArray" then m.pickedCap = ctx.prevPicked.cap
        Bufq_onReplanFailed(kind)
        m.pendingAudioIndex = -1
        if m.hud.visible then buildHudRows()
        return
    end if
    plan = resp.data.playback_plan
    if PlaybackCaps_planProblem(resp.data) <> "" then
        if Recovery_takeFailedReplan(resp) then return
        setBuffering(false)
        if failText <> "" then m.global.toast = failText
        if (kind = "quality" or kind = "bq") and prevQuality <> invalid then m.qualityPref = prevQuality
        if kind = "quality" and Type(ctx.prevPicked) = "roAssociativeArray" then m.pickedCap = ctx.prevPicked.cap
        Bufq_onReplanFailed(kind)
        m.pendingAudioIndex = -1
        if m.hud.visible then buildHudRows()
        return
    end if
    PlaybackCaps_notePlanFeatures(resp.data)
    Bufq_noteDecision(resp.data)
    print PlaybackCaps_diagLine(m.lastRequestBody, plan)
    resumeAt = m.position
    ' The audio pick this replan was for, described on the file it was picked on.
    audioBody = invalid
    oldAudio = serverAudioTracks()
    if kind = "audio" and audioIndex >= 0 and audioIndex < oldAudio.Count() then audioBody = SeriesChoice_audioFromCatalog(oldAudio[audioIndex], audioIndex)
    opts = { resumeAt: resumeAt, subtitleTrackId: Subs_selectedTrackId(), mountKind: kind }
    newFile = planFileId(plan)
    movedFile = newFile <> "" and newFile <> m.fileId
    if movedFile then
        ' A quality change (or any other replan) can land on another version of the title, which the
        ' server has already committed (Silo Android #684). Adopt it, and carry the subtitle by identity.
        opts.subtitleFrom = Subs_selectedTrack()
        if opts.subtitleFrom = invalid then opts.subtitleFrom = { language: "", forced: false, hearingImpaired: false, source: "", codec: "", rawLabel: "" }
        adoptVersion(newFile)
    end if
    m.video.control = "stop"
    applyPlan(plan, opts)
    ' A reconnect keeps the viewer's pause.
    if kind = "reconnect" and m.rec.outagePaused then m.pauseAfterStart = true
    Trickplay_bind(m.itemId, planFileId(plan))
    if planFileId(plan) <> m.markersFileId then adoptFileMarkers(planFileId(plan))
    if kind = "audio" and audioIndex >= 0 then
        m.chosenAudioIndex = audioIndex
        if audioBody <> invalid and audioCommitted(audioBody, plan, movedFile) then saveSeriesAudio(audioBody)
    end if
    m.pendingAudioIndex = -1
    ' The overlay was rebuilt when the picker closed, before this answer: refresh it with the new plan.
    if m.hud.visible then buildHudRows()
    maybeRecoverSilentRemux(plan)
end sub

' The plan plays the audio this pick asked for: the same position on the file it was picked on,
' or, after a move to another version, the track the pick names there (SeriesAudioChoice.isCommittedAt).
function audioCommitted(body as object, plan as object, movedFile as boolean) as boolean
    committed = -1
    if plan.selected_tracks <> invalid and plan.selected_tracks.audio <> invalid then committed = Int(Num_or(plan.selected_tracks.audio.index, -1))
    if committed < 0 then return not movedFile
    if not movedFile then return committed = Int(Num_or(body.audio_track_index, -1))
    return SeriesChoice_resolveAudio(body, serverAudioTracks()) = committed
end function

' Makes another version of the title the playing file (its tracks, subtitle tools and sync state).
sub adoptVersion(fileId as string)
    Diag_log("[siku-playback] replan moved to file " + fileId + " from " + m.fileId)
    m.fileId = fileId
    m.version = invalid
    if m.watch <> invalid then
        for each v in Arr_or(m.watch.versions)
            if v <> invalid and Str_orEmpty(v.file_id) = fileId then m.version = v
        end for
    end if
    m.chosenAudioIndex = -1
    m.subs.syncLoaded = false
    m.subs.sync = { available: false, external: false, entries: {}, polledMs: {}, loadedTiming: {} }
    if m.subsSyncTimer <> invalid then m.subsSyncTimer.control = "stop"
end sub

' On a direct-played file the server names the track to play (client_selected_audio_track_v1) and
' the Video node selects it: availableAudioTracks lists the container's tracks in order.
sub applyPlannedAudioTrack()
    if m.plannedAudioApplied or m.plan = invalid then return
    tracks = Arr_or(m.video.availableAudioTracks)
    if tracks.Count() = 0 then return
    m.plannedAudioApplied = true
    if LCase(Str_orEmpty(m.plan.delivery)) <> "original_http" then return
    if m.plan.selected_tracks = invalid or m.plan.selected_tracks.audio = invalid then return
    idx = Int(Num_or(m.plan.selected_tracks.audio.index, -1))
    if idx < 0 then return
    ' Roku may list fewer tracks than the file has (ones it cannot decode): match by position when the
    ' lists agree, else by a language only that track has (SeriesChoice_rokuAudioIndex).
    at = SeriesChoice_rokuAudioIndex(serverAudioTracks(), tracks, idx)
    if at < 0 and serverAudioTracks().Count() = 0 and idx < tracks.Count() then at = idx
    if at < 0 then
        Diag_log("[siku-playback] planned audio track " + idx.ToStr() + " not found among the Roku's " + tracks.Count().ToStr() + " track(s); leaving the Roku's pick")
        return
    end if
    if at <> idx then Diag_log("[siku-playback] planned audio track " + idx.ToStr() + " matched by language to Roku track " + at.ToStr())
    if Str_orEmpty(m.video.audioTrack) <> Str_orEmpty(tracks[at].Track) then m.video.audioTrack = tracks[at].Track
end sub

' ---------- Server-side audio tracks ----------
' A remux or transcode carries one audio track, so the Roku lists none (or one); the file's other
' tracks are the version's audio_tracks and switching is a track_change replan, as on Android TV.
' A direct-played MKV exposes its tracks to the Video node and switches locally.

function serverAudioTracks() as object
    if m.version = invalid then return []
    return Arr_or(m.version.audio_tracks)
end function

function useServerAudioList() as boolean
    return Arr_or(m.video.availableAudioTracks).Count() <= 1 and serverAudioTracks().Count() > 1
end function

' The ordinal the plan plays (selected_tracks.audio.index), else the one the viewer last chose
' (a plan that omits selected_tracks), else what Auto would resolve to.
function currentServerAudioIndex() as integer
    tracks = serverAudioTracks()
    if m.plan <> invalid and m.plan.selected_tracks <> invalid and m.plan.selected_tracks.audio <> invalid then
        idx = Int(Num_or(m.plan.selected_tracks.audio.index, -1))
        if idx >= 0 and idx < tracks.Count() then return idx
    end if
    if m.chosenAudioIndex >= 0 and m.chosenAudioIndex < tracks.Count() then return m.chosenAudioIndex
    return Tracks_autoAudioOrdinal(m.version)
end function

sub requestAudioTrackChange(idx as integer)
    if m.plan = invalid or m.sessionId = "" then return
    tracks = serverAudioTracks()
    if idx < 0 or idx >= tracks.Count() or idx = currentServerAudioIndex() then return
    selected = {}
    if m.plan.selected_tracks <> invalid then selected = AA_copy(m.plan.selected_tracks)
    selected.audio = { id: Tracks_audioId(m.fileId, idx), index: idx }
    if Replan_busy() then
        ' One replan at a time: shown as "Applying…" and sent when the one in flight has landed.
        Replan_queue({ slot: "audio", index: idx })
        if m.hud.visible then buildHudRows()
        return
    end if
    ' Shown as "Greek · Applying…" until the new plan is in; the HUD is rebuilt when it lands.
    m.pendingAudioIndex = idx
    sendReplan("track_change", "audio", invalid, selected)
end sub

' ---------- Keys ----------

' ---------- Voice transport (Roku voice remote; VoiceTransport.brs) ----------

' MainScene.handleTransport hands a transport event here and answers Roku with the status.
' Refused while nothing is playing yet, while a replan / seek re-anchor / recovery answer is
' pending, or while the error screen is up; seeks go through seekToSource (re-anchoring,
' trickplay and the scrubber stay consistent) with the remote's own skip sizes.
function voiceTransport(info as dynamic) as object
    reason = voiceRefusal()
    st = Str_orEmpty(m.video.state)
    ' debugVoice (simulator): brs-engine's media node stays "none", so it counts as buffering there.
    if st = "none" and m.voiceDebugDone then st = "buffering"
    if reason = "" and st <> "playing" and st <> "paused" and st <> "buffering" then reason = "state_" + st
    cmd = invalid
    if reason = "" then
        cmd = Voice_parse(info, skipBackSeconds(), skipForwardSeconds())
        if cmd = invalid then reason = "unsupported"
    end if
    if reason <> "" then return { "status": "error.generic", "reason": reason }
    if cmd.action = "stop" then
        viewerExit()
    else if cmd.action = "pause" then
        viewerInteracted()
        if st <> "paused" then m.video.control = "pause"
    else if cmd.action = "play" then
        viewerInteracted()
        if st = "paused" then m.video.control = "resume"
    else
        t = Voice_target(m.position, cmd.delta, cmd.toStart, m.duration)
        if t = invalid then return { "status": "error.generic", "reason": "no_duration" }
        if HoldSeek_active() then HoldSeek_stop()
        if m.scrubbing then cancelScrub()
        fromPos = m.position
        viewerInteracted()
        seekToSource(t.target)
        fb = Voice_feedback(fromPos, t.target)
        if fb <> "" then showFeedback(fb)
        return { "status": t.status, "target": Int(t.target) }
    end if
    return { "status": "success" }
end function

' Why the player cannot take a voice command now ("" when it can), for the [siku-voice] line.
function voiceRefusal() as string
    if m.closing or m.finished then return "closing"
    if m.errorGroup.visible then return "error_shown"
    if m.plan = invalid or m.sessionId = "" then return "loading"
    if m.replanPending then return "replanning"
    if m.reanchorBusy then return "reanchoring"
    if m.rec <> invalid then
        if m.rec.inFlight then return "recovering"
        if m.rec.waiting then return "reconnecting"
    end if
    if m.subs <> invalid then
        if Str_orEmpty(m.subs.adoptId) <> "" then return "replanning"
    end if
    return ""
end function

' debugVoice: 8 s after the first plan (the simulator is busy loading before that) is mounted, MainScene receives the event a voice command
' would send (so the routing, the checks and the console line run as on a device).
sub Voice_debugArm()
    if m.voiceDebugDone or m.top.params = invalid then return
    spec = Str_orEmpty(m.top.params.debugVoice)
    if spec = "" then return
    m.voiceDebugDone = true
    m.voiceDebugTimer = CreateObject("roSGNode", "Timer")
    m.voiceDebugTimer.duration = 8
    m.voiceDebugTimer.observeField("fire", "Voice_debugFire")
    m.top.appendChild(m.voiceDebugTimer)
    m.voiceDebugTimer.control = "start"
end sub

sub Voice_debugFire()
    scene = m.top.getScene()
    if scene = invalid or m.closing then return
    Diag_log("[siku-voice] debugVoice: injecting " + Str_orEmpty(m.top.params.debugVoice))
    scene.callFunc("handleTransport", Voice_debugInfo(Str_orEmpty(m.top.params.debugVoice)))
end sub

' debugSkipPill=1: 8 s after the first plan, the skip pills are told playback plays inside the file's
' first intro, recap or credits range (brs-engine's Video node plays nothing and reports no position),
' so the timed pill, its fill, its timeout and the returned pill can be watched in the simulator.
sub Skip_debugArm()
    if m.skipDebugDone = true or m.top.params = invalid then return
    if not PlaybackCaps_truthy(m.top.params.debugSkipPill) then return
    m.skipDebugDone = true
    m.skipDebugTimer = CreateObject("roSGNode", "Timer")
    m.skipDebugTimer.duration = 8
    m.skipDebugTimer.observeField("fire", "Skip_debugFire")
    m.top.appendChild(m.skipDebugTimer)
    m.skipDebugTimer.control = "start"
end sub

sub Skip_debugFire()
    if m.closing then return
    first = invalid
    for each mk in m.markers
        if first = invalid and mk.kind <> "preview" then first = mk
    end for
    if first = invalid then
        Diag_log("[siku-playback] debugSkipPill: the file has no skip range")
        return
    end if
    m.position = first.start + 1
    Diag_log("[siku-playback] debugSkipPill: playing at " + Int(m.position).ToStr() + " s inside " + first.kind)
    skipEvent({ type: "player", state: "playing" })
    skipEvent({ type: "position", seconds: m.position })
end sub

' debugDeepLink=<seconds>: that long after the first plan, MainScene receives a content deep link
' for this item (inputArgs, as Roku sends one while the channel runs), so a link arriving over a
' playing player can be watched in the simulator (MainScene replaces the player).
sub DeepLink_debugArm()
    if m.deepLinkDebugDone = true or m.top.params = invalid then return
    secs = Int(Num_or(m.top.params.debugDeepLink, 0))
    if secs <= 0 then return
    m.deepLinkDebugDone = true
    m.deepLinkDebugTimer = CreateObject("roSGNode", "Timer")
    m.deepLinkDebugTimer.duration = secs
    m.deepLinkDebugTimer.observeField("fire", "DeepLink_debugFire")
    m.top.appendChild(m.deepLinkDebugTimer)
    m.deepLinkDebugTimer.control = "start"
end sub

sub DeepLink_debugFire()
    scene = m.top.getScene()
    if scene = invalid or m.closing then return
    Diag_log("[siku-playback] debugDeepLink: a content deep link arrives for " + m.itemId)
    scene.inputArgs = { contentId: m.itemId, mediaType: "movie" }
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then
        if (key = "left" or key = "right") and m.scrubbing then endHold()
        if key = "left" then HoldSeek_release(-1)
        if key = "right" then HoldSeek_release(1)
        return false
    end if
    if m.closing then return true
    if HoldSeek_active() then return HoldSeek_handleKey(key)
    if m.errorGroup.visible then
        if key = "back" then
            viewerExit()
            return true
        else if key = "left" or key = "right" then
            if m.retryBtn.hasFocus() then m.errorCloseBtn.setFocus(true) else m.retryBtn.setFocus(true)
            return true
        end if
        return true
    end if
    if m.picker.visible or m.subsDialog.visible then return true
    if Bufq_handleKey(key) then return true
    if m.upNext.visible then return handleUpNextKey(key)
    if m.hud.visible then return handleHudKey(key)
    if key = "play" then
        togglePlay()
        return true
    end if
    if m.controls.visible then return handleControlsKey(key)
    return handleCleanKey(key)
end function

function handleUpNextKey(key as string) as boolean
    btns = m.upNextButtons
    if m.onDeckRow.hasFocus() then
        ' The row handles left/right/OK itself; Up returns to the panel's last button.
        if key = "up" and btns.Count() > 0 then
            m.upNextIndex = btns.Count() - 1
            focusUpNext()
        else if key = "back" then
            keepWatching()
        end if
        return true
    end if
    cur = invalid
    if m.upNextIndex < btns.Count() then cur = btns[m.upNextIndex]
    onKeep = m.upNextPaired = true and cur <> invalid and cur.isSameNode(m.unKeepBtn)
    onExit = m.upNextPaired = true and cur <> invalid and cur.isSameNode(m.unBackBtn)
    if key = "right" and onKeep then
        m.upNextIndex = m.upNextIndex + 1
        focusUpNext()
    else if key = "left" and onExit then
        m.upNextIndex = m.upNextIndex - 1
        focusUpNext()
    else if key = "down" then
        ' From the shared row's left button Down skips its neighbour.
        stepDown = 1
        if onKeep then stepDown = 2
        if m.upNextIndex + stepDown <= btns.Count() - 1 then
            m.upNextIndex = m.upNextIndex + stepDown
            focusUpNext()
        else if onDeckShown() and m.onDeckGroup.visible then
            m.onDeckRow.setFocus(true)
        end if
        cancelUpNextCountdown()
        m.unPlayBtn.text = Tx("Play Next Up")
    else if key = "up" then
        stepUp = 1
        if onExit then stepUp = 2
        if m.upNextIndex - stepUp >= 0 then m.upNextIndex = m.upNextIndex - stepUp
        focusUpNext()
    else if key = "back" then
        keepWatching()
    end if
    return true
end function

' The Up Next panel's width (its text column, 620 px) and the gap between the
' shared row's two buttons.
function UpNext_panelWidth() as integer
    return 620
end function

function UpNext_pairGap() as integer
    return 16
end function

function UpNext_pairFits(keepWidth as dynamic, exitWidth as dynamic) as boolean
    k = Num_or(keepWidth, 0)
    e = Num_or(exitWidth, 0)
    if k <= 0 or e <= 0 then return false
    return k + UpNext_pairGap() + e <= UpNext_panelWidth()
end function

function handleHudKey(key as string) as boolean
    if key = "back" then
        closeHud()
        return true
    end if
    if m.hudFocus = "tabs" then
        if key = "left" then
            selectHudTab(m.hudTab - 1)
        else if key = "right" then
            selectHudTab(m.hudTab + 1)
        else if key = "down" then
            if m.hudRows.Count() > 0 then
                m.hudFocus = "rows"
                hudScrollTo(hudInitialRow())
                focusHud()
            end if
        else if key = "up" then
            closeHud()
        end if
        return true
    end if
    ' Rows
    if key = "up" then
        if m.hudRow > 0 then
            hudScrollTo(m.hudRow - 1)
        else
            m.hudFocus = "tabs"
            focusHud()
        end if
    else if key = "down" then
        if m.hudRow < m.hudSpecs.Count() - 1 then hudScrollTo(m.hudRow + 1)
    else if key = "OK" then
        activateHudRow()
    end if
    return true
end function

function handleControlsKey(key as string) as boolean
    rearmHide()
    if key = "back" then
        ' A timed skip pill is dismissed first, and nothing else happens (silo-roku 9b1bccc).
        if not m.scrubbing and m.skipGroup.visible and skipEvent({ type: "back" }) then return true
        cancelScrub()
        hideControls()
        return true
    end if
    zone = m.controlsZone
    if m.skipBtn.hasFocus() and m.skipGroup.visible then zone = "skip"
    if zone = "scrubber" then
        if key = "left" then
            nudgeScrub(-1)
        else if key = "right" then
            nudgeScrub(1)
        else if key = "OK" then
            commitScrub()
        else if key = "down" then
            cancelScrub()
            m.controlsZone = "transport"
            focusControls()
        else if key = "up" then
            if m.skipGroup.visible and m.skipBtn.visible then
                cancelScrub()
                m.controlsZone = "skip"
                m.skipBtn.setFocus(true)
            end if
        else if key = "rewind" or key = "replay" then
            onSkipBack()
        else if key = "fastforward" then
            onSkipForward()
        end if
        return true
    else if zone = "skip" then
        if key = "down" then
            m.controlsZone = "scrubber"
            focusControls()
        else if key = "left" or key = "right" then
            ' A focused skip pill must not block seeking (Silo Android #928): a tap skips by the
            ' seek interval, a hold starts hold-to-seek, as with the controls hidden; the pill keeps
            ' focus while it stays up (skipPillGone hands focus on when it goes).
            if key = "left" then HoldSeek_pressOnPill(-1) else HoldSeek_pressOnPill(1)
        else if key = "rewind" or key = "replay" then
            onSkipBack()
        else if key = "fastforward" then
            onSkipForward()
        end if
        return true
    end if
    ' Transport row
    btns = transportButtons()
    if key = "left" then
        if m.transportIndex > 0 then
            m.transportIndex = m.transportIndex - 1
            btns[m.transportIndex].setFocus(true)
        end if
    else if key = "right" then
        if m.transportIndex < btns.Count() - 1 then
            m.transportIndex = m.transportIndex + 1
            btns[m.transportIndex].setFocus(true)
        end if
    else if key = "up" then
        m.controlsZone = "scrubber"
        focusControls()
    else if key = "down" then
        hideControls()
    else if key = "rewind" or key = "replay" then
        onSkipBack()
    else if key = "fastforward" then
        onSkipForward()
    else if key = "options" then
        openHud(1)
    else if key = "OK" then
        ' A focused button handles OK itself; this is the fallthrough when none is focused.
        focusControls()
    end if
    return true
end function

function handleCleanKey(key as string) as boolean
    if key = "back" then
        ' Back on the timed pill dismisses it (resolving its range) and does nothing else.
        if m.skipGroup.visible and skipEvent({ type: "back" }) then return true
        viewerExit()
        return true
    else if key = "left" or key = "right" then
        ' A tap skips on release; a hold starts hold-to-seek (PlayerHoldSeek.brs).
        if key = "left" then HoldSeek_press(-1) else HoldSeek_press(1)
        return true
    else if key = "rewind" or key = "replay" then
        onSkipBack()
        return true
    else if key = "fastforward" then
        onSkipForward()
        return true
    else if key = "down" then
        openHud(2)
        return true
    else if key = "options" then
        openHud(1)
        return true
    else if key = "up" or key = "OK" then
        if m.plan <> invalid then showControls()
        return true
    end if
    return false
end function
