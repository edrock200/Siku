' Builds the protocol-v3 playback bodies (docs/api-spec.md §8.2) from what the Roku device reports.
' Everything here is "declared" evidence: the server matches the flat codec lists and never
' walks video_decode[], so we don't fabricate profile/level entries we cannot observe.
' Modeled on the web client's SV/web/src/player/client-context-v3.ts and the Android TV
' PlaybackCapabilityDetector (decoder facts ∩ display facts, then the user's HDR settings).
'
' What the server needs to copy audio instead of converting it (internal/playback/
' capabilities_v3.go audioEligibilityV3 and plan_v3.go deliverySupportsAudioClaimV3): under
' "declared" evidence a passthrough claim is never validated, so the source codec must be in
' codecs_audio AND in the chosen delivery's audio_decode_codecs. audio_passthrough_codecs is
' informational at this tier (a validated passthrough claim needs audio_evidence "exact",
' client_features "layout_aware_passthrough" and per-codec channel/layout entries, which Roku
' cannot attest). The Roku Video node decides decode-vs-passthrough by itself, so every codec
' CanDecodeAudio accepts (decoded or passed to the HDMI sink) goes in codecs_audio.
' SPDX-License-Identifier: AGPL-3.0-or-later

' Probes the device once. Returns {codecsVideo, codecsAudio, passthroughAudio, containers,
' maxResolution, decodes4K, display: {known, hdr10, hdr10Plus, hlg, dolbyVision}, videoMode,
' displayMode, uiResolution, audioOutput, audioChannels, audioDecodeInfo, device}.
' The user's HDR settings are applied later (PlaybackCaps_hdrDetails), never cached here.
function PlaybackCaps_probe() as object
    if m.playbackProbe <> invalid then return m.playbackProbe
    return PlaybackCaps_reprobe()
end function

' Roku asks that codec support be queried before every playback rather than cached: the answers
' change when a soundbar or receiver is switched on, or the HDMI audio mode changes. PlayerScreen
' calls this at each start; PlaybackCaps_probe() then serves the fresh result for the session.
function PlaybackCaps_reprobe() as object
    di = CreateObject("roDeviceInfo")

    ' Video decoders, probed the way Roku documents CanDecodeVideo: Codec ("mpeg4 avc", "hevc",
    ' "vp9", "av1"), Profile ("high", "main 10", "profile 2", ...) and Level ("5.1" = 4K60,
    ' "5" = 4K30, "4.1"/"4.2" = 1080p). The flat codecs_video list is what the server matches
    ' under "declared" evidence; the detailed video_decode[] entries carry the profiles, levels,
    ' bit depths and frame sizes each probe confirmed (empty lists mean "unconstrained").
    codecsVideo = []
    videoDecode = []
    decodes4K = false
    for each spec in PlaybackCaps_videoProbeSpecs()
        base = PlaybackCaps_canDecodeVideo(di, { Codec: spec.rokuCodec })
        if base or spec.codec = "h264" then
            codecsVideo.Push(spec.codec)
            entry = PlaybackCaps_probeDecoder(di, spec)
            if Num_or(entry.max_height, 0) >= 2160 then decodes4K = true
            videoDecode.Push(entry)
        end if
    end for

    ' Output facts. GetVideoMode is the video output ("1080p", "2160p", "2160p60"); GetDisplayMode /
    ' GetUIResolution describe the UI canvas, which is 1080p (or 720p) even on a 4K TV, so they
    ' must never feed max_resolution.
    videoMode = LCase(PlaybackCaps_str(di.GetVideoMode()))
    displayMode = LCase(PlaybackCaps_str(di.GetDisplayMode()))
    uiRes = ""
    ui = di.GetUIResolution()
    if ui <> invalid then uiRes = PlaybackCaps_str(ui.name)
    maxRes = "1080p"
    if decodes4K or Instr(1, videoMode, "2160") > 0 or Instr(1, videoMode, "4320") > 0 or Instr(1, videoMode, "4k") > 0 then maxRes = "2160p"
    displayType = LCase(PlaybackCaps_str(di.GetDisplayType()))
    ' The output's refresh rate, from "2160p60" / "1080p" (Roku lists 60 Hz modes without the
    ' suffix). Used for diagnostics and the decoder frame-rate ceilings.
    outputFps = 60
    pIdx = Instr(1, videoMode, "p")
    if pIdx > 0 and Len(videoMode) > pIdx then
        fps = Int(Val(Mid(videoMode, pIdx + 1)))
        if fps > 0 then outputFps = fps
    end if

    ' Audio. CanDecodeAudio answers true when the codec is decoded on the box or passed through to
    ' the HDMI device; a probe with PassThru set asks for the passthrough path specifically. Both
    ' are read loosely (the result keys are documented but a simulator may omit them).
    codecsAudio = ["aac", "mp3"]
    passthroughAudio = []
    surround = []
    for each c in ["ac3", "eac3", "dts", "truehd", "flac", "opus", "vorbis", "alac"]
        ' Lower-case quoted keys: Roku OS before 14.1 matches CanDecodeAudio keys case-sensitively.
        ok = PlaybackCaps_canDecodeAudio(di, { "codec": c })
        pt = PlaybackCaps_canDecodeAudio(di, { "codec": c, "passthru": 1 })
        if ok or pt then codecsAudio.Push(c)
        if pt then passthroughAudio.Push(c)
        if (ok or pt) and PlaybackCaps_canDecodeAudio(di, { "codec": c, "chcnt": 6 }) then surround.Push(c)
    end for
    ' Settings › Playback › Force Dolby Audio Passthrough: the viewer vouches for AC3 / E-AC3 when
    ' the HDMI capability list leaves them out (seen on device: a DV TV advertising LPCM only).
    forcedDolby = Settings_forceDolbyPassthrough()
    forcedAudio = []
    if forcedDolby then
        for each c in ["ac3", "eac3"]
            if not PlaybackCaps_has(codecsAudio, c) then
                codecsAudio.Push(c)
                forcedAudio.Push(c) ' declared only because of the setting; PlayerScreen warns when it plays
            end if
            if not PlaybackCaps_has(passthroughAudio, c) then passthroughAudio.Push(c)
            if not PlaybackCaps_has(surround, c) then surround.Push(c)
        end for
    end if
    ' Multichannel AAC: some Rokus decode AAC 5.1 (a TCL TV did), others not (an Ultra answered
    ' no and then played 5.1 AAC plans as stereo or silence). Read by PlaybackCaps_aacStereoCeiling.
    multichannelAac = PlaybackCaps_canDecodeAudio(di, { "codec": "aac", "chcnt": 6 })
    audioOutput = PlaybackCaps_str(di.GetAudioOutputChannel())
    ' jellyfin-roku (deviceCapabilities.bs): with the system output in "5.1 surround", AC3 plays even
    ' when CanDecodeAudio reports a false negative on some receivers; assume it, as Jellyfin does.
    if LCase(audioOutput) = "5.1 surround" and not PlaybackCaps_has(codecsAudio, "ac3") then
        codecsAudio.Push("ac3")
        surround.Push("ac3")
    end if
    audioChannels = 2
    if Instr(1, audioOutput, "7.1") > 0 then
        audioChannels = 8
    else if Instr(1, audioOutput, "5.1") > 0 then
        audioChannels = 6
    end if
    decodeInfo = {}
    try
        info = di.GetAudioDecodeInfo()
        if info <> invalid and Type(info) = "roAssociativeArray" then decodeInfo = info
    catch e
        decodeInfo = {} ' e: the simulator may not implement it; "unknown" is fine
        if e = invalid then decodeInfo = {}
    end try

    ' The MPEG-TS copy lane (hls_copy_mpegts_v1): what this Roku plays from TS segments, probed
    ' with the container named, as jellyfin-roku probes for its TS-only HLS profiles.
    ts = PlaybackCaps_probeTs(di, forcedDolby, audioOutput)

    props = di.GetDisplayProperties()
    display = { known: false, hdr10: false, hdr10Plus: false, hlg: false, dolbyVision: false }
    if props <> invalid and Type(props) = "roAssociativeArray" and props.Count() > 0 then
        display.known = true
        display.hdr10 = PlaybackCaps_truthy(props.Hdr10)
        display.hdr10Plus = PlaybackCaps_truthy(props.Hdr10Plus)
        display.hlg = PlaybackCaps_truthy(props.Hlg)
        display.dolbyVision = PlaybackCaps_truthy(props.DolbyVision)
    end if

    osv = di.GetOSVersion()
    osVersion = ""
    if osv <> invalid then osVersion = PlaybackCaps_str(osv.major) + "." + PlaybackCaps_str(osv.minor) + "." + PlaybackCaps_str(osv.revision)

    m.playbackProbe = {
        forcedDolby: forcedDolby
        forcedAudio: forcedAudio
        codecsVideo: codecsVideo
        videoDecode: videoDecode
        codecsAudio: codecsAudio
        passthroughAudio: passthroughAudio
        surroundAudio: surround
        multichannelAac: multichannelAac
        containers: ["mp4", "m4v", "mov", "mkv"]
        maxResolution: maxRes
        decodes4K: decodes4K
        display: display
        videoMode: videoMode
        displayMode: displayMode
        displayType: displayType
        outputFps: outputFps
        uiResolution: uiRes
        audioOutput: audioOutput
        audioChannels: audioChannels
        audioDecodeInfo: decodeInfo
        ts: ts
        device: {
            platform: "roku"
            os_version: osVersion
            manufacturer: "Roku"
            model: PlaybackCaps_str(di.GetModel())
            platform_details: {
                model_name: PlaybackCaps_str(di.GetModelDisplayName())
                video_mode: videoMode
                display_mode: displayMode
                display_type: displayType
                output_frame_rate: outputFps.ToStr()
                ui_resolution: uiRes
                audio_output: audioOutput
            }
        }
    }
    return m.playbackProbe
end function

' The decoders to probe: the server's codec name, Roku's CanDecodeVideo name, the profiles Roku
' documents for it (10-bit first) and the bit depth each profile implies.
function PlaybackCaps_videoProbeSpecs() as object
    return [
        { codec: "h264", rokuCodec: "mpeg4 avc", profiles: ["high", "main", "baseline"], depth10: [] }
        { codec: "hevc", rokuCodec: "hevc", profiles: ["main 10", "main"], depth10: ["main 10"] }
        { codec: "vp9", rokuCodec: "vp9", profiles: ["profile 2", "profile 0"], depth10: ["profile 2"] }
        { codec: "av1", rokuCodec: "av1", profiles: ["main"], depth10: ["main"] }
    ]
end function

' One video_decode[] entry: the profiles that pass, the highest level that passes (as the
' integer the contract uses: "5.1" → 51) and the frame size / rate that level stands for.
function PlaybackCaps_probeDecoder(di as object, spec as object) as object
    profiles = []
    depths = [8]
    for each pr in spec.profiles
        if PlaybackCaps_canDecodeVideo(di, { "codec": spec.rokuCodec, "profile": pr }) then
            profiles.Push(pr)
            for each d10 in spec.depth10
                if d10 = pr and depths.Count() = 1 then depths.Push(10)
            end for
        end if
    end for
    probeProfile = ""
    if profiles.Count() > 0 then probeProfile = profiles[0]
    ' Levels, highest first: 5.1 = 3840x2160 @ 60, 5 = 3840x2160 @ 30, 4.2 / 4.1 = 1920x1080 @ 60.
    tiers = [
        { level: "5.1", num: 51, w: 3840, h: 2160, fps: 60 }
        { level: "5", num: 50, w: 3840, h: 2160, fps: 30 }
        { level: "4.2", num: 42, w: 1920, h: 1080, fps: 60 }
        { level: "4.1", num: 41, w: 1920, h: 1080, fps: 60 }
    ]
    levels = []
    maxW = 0
    maxH = 0
    maxFps = 0
    for each t in tiers
        fmt = { "codec": spec.rokuCodec, "level": t.level }
        if probeProfile <> "" then fmt["profile"] = probeProfile
        if PlaybackCaps_canDecodeVideo(di, fmt) then
            levels.Push(t.num)
            if maxH = 0 then
                maxW = t.w
                maxH = t.h
                maxFps = t.fps
            end if
        end if
    end for
    entry = { codec: spec.codec, hardware: true, profiles: profiles, levels: levels, bit_depths: depths }
    if maxH > 0 then
        entry.max_width = maxW
        entry.max_height = maxH
        entry.max_frame_rate = maxFps
    end if
    return entry
end function

' What the HLS delivery may declare when the server packages copied video as MPEG-TS
' (hls_copy_mpegts_v1). Roku's streaming spec lists HLS in TS with H.264 or HEVC video and AAC,
' AC3 or E-AC3 audio, so only those are probed, each with "container": "ts":
'  - hevc: only when Main 10 at level 5.1 (4K60) decodes from TS. A box that takes HEVC only up to
'    1080p would otherwise be sent a 4K copy it cannot play, so it keeps H.264 (a transcode).
'  - audio: decoded on the box or passed to the HDMI sink (passthru 1), as for direct play; the
'    Force Dolby Audio Passthrough setting and the "5.1 surround" AC3 assumption apply here too.
' Returns { hevc, audio, passthrough }. Unverified on a device (see docs/upstream/
' silo-server-roku-hls-audio.md); the [siku-playback] caps show what was found (tsvideo=, tsaudio=).
function PlaybackCaps_probeTs(di as object, forcedDolby as boolean, audioOutput as string) as object
    hevc = PlaybackCaps_canDecodeVideo(di, { "codec": "hevc", "profile": "main 10", "level": "5.1", "container": "ts" })
    passthrough = []
    ' AAC is the HLS baseline every Roku decodes (declared even where a simulator lacks the probe).
    audio = ["aac"]
    for each c in ["ac3", "eac3"]
        ok = PlaybackCaps_canDecodeAudio(di, { "codec": c, "container": "ts" })
        pt = PlaybackCaps_canDecodeAudio(di, { "codec": c, "passthru": 1, "container": "ts" })
        if forcedDolby then pt = true
        if c = "ac3" and LCase(audioOutput) = "5.1 surround" then ok = true
        if ok or pt then audio.Push(c)
        if pt then passthrough.Push(c)
    end for
    return { hevc: hevc, audio: audio, passthrough: passthrough }
end function

function PlaybackCaps_str(v as dynamic) as string
    if v = invalid then return ""
    if Type(v) = "roString" or Type(v) = "String" then return v
    if Type(v) = "roInt" or Type(v) = "roInteger" or Type(v) = "Integer" then return v.ToStr()
    if Type(v) = "roFloat" or Type(v) = "Float" or Type(v) = "roDouble" or Type(v) = "Double" then return Int(v).ToStr()
    if Type(v) = "roBoolean" or Type(v) = "Boolean" then
        if v then return "true"
        return "false"
    end if
    return ""
end function

function PlaybackCaps_canDecodeVideo(di as object, fmt as object) as boolean
    r = invalid
    try
        r = di.CanDecodeVideo(fmt)
    catch e
        r = invalid ' e: a simulator without the probe; "no" is the safe answer
        if e = invalid then r = invalid
    end try
    return r <> invalid and Type(r) = "roAssociativeArray" and PlaybackCaps_truthy(r.Result)
end function

function PlaybackCaps_canDecodeAudio(di as object, fmt as object) as boolean
    r = invalid
    try
        r = di.CanDecodeAudio(fmt)
    catch e
        r = invalid ' e: a simulator without the probe; "no" is the safe answer
        if e = invalid then r = invalid
    end try
    if r = invalid or Type(r) <> "roAssociativeArray" or not PlaybackCaps_truthy(r.Result) then return false
    ' A PassThru probe that the device answered by changing the passthrough flag is a "no".
    if fmt.DoesExist("passthru") and r.passthru <> invalid and not PlaybackCaps_truthy(r.passthru) then return false
    return true
end function

' true / 1 / "true" / "1" as a boolean. The device may report a flag as Boolean or Integer, and
' comparing an Integer with a Boolean throws Type Mismatch on a real Roku.
function PlaybackCaps_truthy(v as dynamic) as boolean
    t = Type(v)
    if t = "roBoolean" or t = "Boolean" then return v
    if t = "roInt" or t = "roInteger" or t = "Integer" or t = "roLongInteger" or t = "LongInteger" or t = "roFloat" or t = "Float" or t = "roDouble" or t = "Double" then return v <> 0
    if t = "roString" or t = "String" then
        l = LCase(v.Trim())
        return l = "true" or l = "1"
    end if
    return false
end function

' client_features we advertise. No header refresh (a Video node cannot change its headers).
' hls_subtitle_renditions_v1 (Silo Android #611): a server_transcode_hls plan may carry the
' selected embedded text subtitle as a WebVTT SUBTITLES rendition of its own HLS stream instead of
' a whole-file sidecar extraction. Android offers it only for its own HLS player (not a Cast
' receiver); Siku's HLS is always the Roku's own Video node, which lists in-manifest WebVTT
' renditions in availableSubtitleTracks. It changes nothing for direct play, and a rendition the
' Roku cannot find is handed back with failure_recovery (subtitle_hls_rendition_failed), which
' returns the sidecar plan (PlayerScreen.failHlsRendition). Needs a device test.
' hls_remux_subtitle_renditions_v1 (only meaningful with the one above): a server_remux_hls copy
' carries the track the same way, on a subtitle playlist cut at the remux's keyframes. It matters
' only on the MPEG-TS copy lane; an fMP4 remux is handed back anyway (maybeRecoverSilentRemux).
' seek_reanchor_v1 is a server feature; like Silo's Android apps, Siku lists it too when the
' server advertises it, since it answers can_seek_anywhere:false plans with seek_reanchor replans
' (PlayerSeekReanchor.brs).
' hls_subtitle_renditions_all_v1 (Silo Android #770, instant-subtitles contract C3; extends the
' two above): every embedded text track of an HLS plan becomes a WebVTT rendition of its stream,
' each inventory row naming its own (hls_rendition { group_id, name, index }), so the player
' switches among them, or to Off, on the stream it plays. Listed only when the server advertises it.
' embedded_subtitles_v1 asks for native embedded subtitles (PlaybackCaps_nativeEmbedded); it goes
' only to a server that advertises native_embedded_limitations_v1, which honours the limitations
' a Roku needs (one without it would plan native for files where Roku draws another track).
' paused_timeout_v1 (Silo Android #1043, silo-roku #107): a session the server ends for staying
' paused past the administrator's limit then answers progress and replans with 410
' playback_session_paused_timeout instead of an administrator's playback_session_ended, so the
' player can say why it left (PlaybackServerEnd.brs). Sent to every server (an older one ignores a
' client feature it does not know) on every video start and replan, since the server keeps it per
' attempt; AudioCaps_startBody takes it out again (audio sessions are not timed out).
function PlaybackCaps_clientFeatures() as object
    out = ["playback_plan_v3", "hls_subtitle_renditions_v1", "hls_remux_subtitle_renditions_v1", "paused_timeout_v1"]
    if PlaybackCaps_serverHas("seek_reanchor_v1") then out.Push("seek_reanchor_v1")
    if PlaybackCaps_allRenditionsNegotiable() then out.Push("hls_subtitle_renditions_all_v1")
    if PlaybackCaps_nativeSubtitlesNegotiable() then out.Push("embedded_subtitles_v1")
    return out
end function

function PlaybackCaps_allRenditionsNegotiable() as boolean
    return PlaybackCaps_serverHas("hls_subtitle_renditions_all_v1")
end function

function PlaybackCaps_nativeSubtitlesNegotiable() as boolean
    return PlaybackCaps_serverHas("native_embedded_limitations_v1")
end function

' The original_http delivery's native_embedded entry (instant-subtitles contract C2). Roku's own
' MKV demuxer lists an embedded text track as "mkv/<Matroska TrackNumber>", which the server sends
' as container_track_id, and draws it in Roku's caption style: SubRip only (ASS draws as plain
' text, MP4 lists no text track). The limitations tell the server what Roku cannot do: select a
' Forced track (not listed), draw the selection on a file whose Forced track is in the playing
' audio's language or whose bitmap track is flagged default (Roku draws that hidden track
' instead, and reports the selection as playing), and hide ASS override tags such as {\an8}.
' Adapted from Silo-Server/silo-roku, AGPL-3.0 (source/playback/capabilities.bs nativeEmbedded;
' its 2026-10-29 native embedded spike on an Ultra, OS 16.0.4, and the 2026-10-30 TCL run).
function PlaybackCaps_nativeEmbedded() as object
    return {
        container: "mkv"
        codecs: ["subrip"]
        track_identity: "container_track_id"
        ass_styling: false
        font_attachments: false
        limitations: ["forced_unlisted", "hidden_track_preemption", "literal_override_tags"]
    }
end function

' "mkv/<id>" for a container_track_id in canonical decimal above 0 (the only form the server
' sends: "4", never "04"), else "".
function PlaybackCaps_nativeName(containerTrackId as dynamic) as string
    t = Type(containerTrackId)
    id = ""
    if t = "roString" or t = "String" or t = "roInt" or t = "roInteger" or t = "Integer" then id = PlaybackCaps_str(containerTrackId)
    if id = "" or Len(id) > 10 or Left(id, 1) = "0" then return ""
    for i = 1 to Len(id)
        if Instr(1, "0123456789", Mid(id, i, 1)) = 0 then return ""
    end for
    return "mkv/" + id
end function

' Whether the plan plays an MKV original (the one stream whose own text tracks Roku lists).
function PlaybackCaps_isMkvOriginal(plan as dynamic) as boolean
    if plan = invalid or Type(plan) <> "roAssociativeArray" then return false
    if LCase(Str_orEmpty(plan.delivery)) <> "original_http" then return false
    st = plan.stream
    if st = invalid or Type(st) <> "roAssociativeArray" then return false
    if LCase(Str_orEmpty(st.protocol)) = "hls" then return false
    c = LCase(Str_orEmpty(st.container))
    return c = "mkv" or c = "matroska"
end function

' The TrackName of the plan's own native embedded subtitle ("mkv/4"), or "": a render decision
' with an embedded selection, no artifact and no rendition, on an MKV original.
function PlaybackCaps_nativeSubtitleName(plan as dynamic) as string
    if not PlaybackCaps_isMkvOriginal(plan) then return ""
    sub_ = plan.subtitle
    if sub_ = invalid or Type(sub_) <> "roAssociativeArray" then return ""
    if LCase(Str_orEmpty(sub_.mode)) <> "render" or sub_.artifact <> invalid or sub_.hls_rendition <> invalid then return ""
    e = sub_.embedded
    if e = invalid or Type(e) <> "roAssociativeArray" then return ""
    return PlaybackCaps_nativeName(e.container_track_id)
end function

' The TrackName Roku lists an inventory row under when the content plays it natively, or "": an
' embedded row the server marks native_selectable on an MKV original, whose container_track_id
' no other row shares.
function PlaybackCaps_nativeRowName(plan as dynamic, row as dynamic) as string
    if row = invalid or Type(row) <> "roAssociativeArray" then return ""
    if not PlaybackCaps_isMkvOriginal(plan) then return ""
    if LCase(Str_orEmpty(row.source)) <> "embedded" or Tracks_subtitleUnplayable(row) then return ""
    if not PlaybackCaps_truthy(row.native_selectable) then return ""
    sub_ = plan.subtitle
    if sub_ <> invalid and LCase(Str_orEmpty(sub_.mode)) = "burn_in" then return ""
    name = PlaybackCaps_nativeName(row.container_track_id)
    if name = "" then return ""
    count = 0
    ' Index loops: callers walk the same inventory array (nested for each shares its iterator).
    inv = Arr_or(sub_.inventory)
    for i = 0 to inv.Count() - 1
        r = inv[i]
        if r <> invalid and Type(r) = "roAssociativeArray" and PlaybackCaps_nativeName(r.container_track_id) = name then count = count + 1
    end for
    if count <> 1 then return ""
    return name
end function

' An inventory row's rendition among the HLS stream's subtitle renditions
' (hls_subtitle_renditions_all_v1), as { group_id, name, index }, or invalid: an HLS plan
' (transcode or copy remux) that does not burn subtitles in, a row with a group, a name and a
' 1-based index, and no other row with the same group and name (a duplicated entry is ignored,
' so that row keeps its sidecar). Silo Android's switchableHlsRendition.
function PlaybackCaps_rowRendition(plan as dynamic, row as dynamic) as dynamic
    if plan = invalid or Type(plan) <> "roAssociativeArray" or row = invalid or Type(row) <> "roAssociativeArray" then return invalid
    r = row.hls_rendition
    if r = invalid or Type(r) <> "roAssociativeArray" then return invalid
    if Tracks_subtitleUnplayable(row) then return invalid
    delivery = LCase(Str_orEmpty(plan.delivery))
    if delivery <> "server_transcode_hls" and delivery <> "server_remux_hls" then return invalid
    if plan.stream = invalid or LCase(Str_orEmpty(plan.stream.protocol)) <> "hls" then return invalid
    sub_ = plan.subtitle
    if sub_ = invalid or Type(sub_) <> "roAssociativeArray" or LCase(Str_orEmpty(sub_.mode)) = "burn_in" then return invalid
    group = Str_orEmpty(r.group_id).Trim()
    name = Str_orEmpty(r.name).Trim()
    index = Int(Num_or(r.index, 0))
    if group = "" or name = "" or index < 1 then return invalid
    same = 0
    inv = Arr_or(sub_.inventory)
    for i = 0 to inv.Count() - 1
        other = inv[i]
        if other <> invalid and Type(other) = "roAssociativeArray" then
            o = other.hls_rendition
            if o <> invalid and Type(o) = "roAssociativeArray" and Str_orEmpty(o.group_id).Trim() = group and Str_orEmpty(o.name).Trim() = name then same = same + 1
        end if
    end for
    if same <> 1 then return invalid
    return { group_id: group, name: name, index: index }
end function

' The 1-based index of the rendition the plan's stream marks DEFAULT=YES, or 0: the plan's own
' (a render/convert decision with an hls_rendition), which the server marks DEFAULT; none under Off.
function PlaybackCaps_defaultRenditionIndex(plan as dynamic) as integer
    if plan = invalid or Type(plan) <> "roAssociativeArray" then return 0
    sub_ = plan.subtitle
    if sub_ = invalid or Type(sub_) <> "roAssociativeArray" then return 0
    mode = LCase(Str_orEmpty(sub_.mode))
    if mode <> "render" and mode <> "convert" then return 0
    if sub_.hls_rendition = invalid or Type(sub_.hls_rendition) <> "roAssociativeArray" then return 0
    selId = Str_orEmpty(sub_.track_id)
    inv = Arr_or(sub_.inventory)
    for i = 0 to inv.Count() - 1
        row = inv[i]
        if row <> invalid and Type(row) = "roAssociativeArray" and Str_orEmpty(row.track_id) = selId then
            r = PlaybackCaps_rowRendition(plan, row)
            if r <> invalid then return r.index
        end if
    end for
    return Int(Num_or(sub_.hls_rendition.index, 0))
end function


' The server's playback capability document (GET /api/v2/playback/capabilities, cached on
' m.global.playbackCaps by PlayerScreen) lists `feature` in features.
function PlaybackCaps_serverHas(feature as string) as boolean
    if not m.global.hasField("playbackCaps") then return false
    c = m.global.playbackCaps
    if c = invalid or Type(c) <> "roAssociativeArray" then return false
    for each f in Arr_or(c.features)
        if f = feature then return true
    end for
    return false
end function

' The same document lists `delivery` (original_http, server_remux_hls, ...) in deliveries.
function PlaybackCaps_serverDelivers(delivery as string) as boolean
    if not m.global.hasField("playbackCaps") then return false
    c = m.global.playbackCaps
    if c = invalid or Type(c) <> "roAssociativeArray" then return false
    for each d in Arr_or(c.deliveries)
        if d = delivery then return true
    end for
    return false
end function

' codec_channel_ceilings_v1: a server that lists it honours a delivery's max_channels_by_codec,
' and under Auto (no audio_track_id in the start) prefers a same-language main track some delivery
' carries unconverted with at least the channels a conversion would keep. A Roku that cannot decode
' multichannel AAC then declares { aac: 2 }: a TrueHD/DTS default with an E-AC-3/AC-3 5.1 sibling
' plays that track copied instead of a stereo AAC conversion, and no 5.1 AAC plan reaches it.
' Adapted from Silo-Server/silo-roku, AGPL-3.0 (source/playback/capabilities.bs deliveries /
' codecCeilings; its device run played AC-3 5.1 copied where the main build had played stereo AAC).
function PlaybackCaps_aacStereoCeiling() as boolean
    p = PlaybackCaps_probe()
    if PlaybackCaps_truthy(p.multichannelAac) then return false
    return PlaybackCaps_serverHas("codec_channel_ceilings_v1")
end function

' hls_copy_mpegts_v1 (silo-server, 2026-10-26): a client that lists it in
' client_playback_context.deliveries.hls.features (not client_features) gets server_remux_hls
' copies of H.264/HEVC packaged as MPEG-TS, which Roku's HLS player reads audio from (pitfall 14).
' Negotiated only when the server advertises the feature and the remux delivery.
function PlaybackCaps_tsCopyNegotiable() as boolean
    if not Settings_tsCopy() then return false
    return PlaybackCaps_serverHas("hls_copy_mpegts_v1") and PlaybackCaps_serverDelivers("server_remux_hls")
end function

' A server_remux_hls plan packaged as MPEG-TS: effective_recipe.segment_container "mpegts" and no
' video_sample_entry (an fMP4 copy always names one). Anything else is the fMP4 remux that Roku
' plays silent.
function PlaybackCaps_isTsRemux(plan as dynamic) as boolean
    if plan = invalid or Type(plan) <> "roAssociativeArray" then return false
    if LCase(Str_orEmpty(plan.delivery)) <> "server_remux_hls" then return false
    r = plan.effective_recipe
    if r = invalid or Type(r) <> "roAssociativeArray" then return false
    return LCase(Str_orEmpty(r.segment_container)) = "mpegts" and Str_orEmpty(r.video_sample_entry) = ""
end function

' The plan's subtitle.hls_rendition when it is a usable one ({group_id, name}), "invalid" when the
' plan has none, or { problem: true } when it carries one in a shape the client must refuse
' (validateForMedia3): only a server_transcode_hls or server_remux_hls (hls_remux_subtitle_
' renditions_v1) plan over hls rendering or converting the selected track, with no artifact or
' embedded decision beside it.
function PlaybackCaps_hlsRendition(plan as dynamic) as dynamic
    if plan = invalid or plan.subtitle = invalid or Type(plan.subtitle) <> "roAssociativeArray" then return invalid
    r = plan.subtitle.hls_rendition
    if r = invalid or Type(r) <> "roAssociativeArray" then return invalid
    sub_ = plan.subtitle
    mode = LCase(Str_orEmpty(sub_.mode))
    selId = ""
    if plan.selected_tracks <> invalid and plan.selected_tracks.subtitle <> invalid then selId = Str_orEmpty(plan.selected_tracks.subtitle.id)
    proto = ""
    if plan.stream <> invalid then proto = LCase(Str_orEmpty(plan.stream.protocol))
    delivery = LCase(Str_orEmpty(plan.delivery))
    ok = (delivery = "server_transcode_hls" or delivery = "server_remux_hls") and proto = "hls"
    ok = ok and (mode = "render" or mode = "convert") and sub_.artifact = invalid and sub_.embedded = invalid
    ok = ok and Str_orEmpty(r.group_id).Trim() <> "" and Str_orEmpty(r.name).Trim() <> ""
    ok = ok and selId <> "" and selId = Str_orEmpty(sub_.track_id)
    if not ok then return { problem: true }
    return { group_id: Str_orEmpty(r.group_id).Trim(), name: Str_orEmpty(r.name).Trim(), trackId: selId }
end function

' client_capabilities block.
function PlaybackCaps_clientCapabilities() as object
    p = PlaybackCaps_probe()
    hd = PlaybackCaps_hdrDetails()
    return {
        video_evidence: "declared"
        audio_evidence: "declared"
        codecs_video: p.codecsVideo
        codecs_video_hardware: p.codecsVideo
        codecs_audio: PlaybackCaps_declaredAudio(p.codecsAudio, PlaybackCaps_serverHas("codec_channel_ceilings_v1"))
        containers: p.containers
        max_resolution: p.maxResolution
        hdr: PlaybackCaps_anyHdr(hd)
        hdr_details: hd
        audio_passthrough: PlaybackCaps_audioPassthrough()
        video_decode: p.videoDecode
    }
end function

function PlaybackCaps_anyHdr(hd as object) as boolean
    return hd.hdr10 = true or hd.hdr10_plus = true or hd.hlg = true or Arr_or(hd.dolby_vision_profiles).Count() > 0
end function

' audio_passthrough block: the codecs the HDMI path takes as a bitstream and the output's channel
' count. No per-codec entries: Roku cannot attest sink layouts, so this stays informational.
function PlaybackCaps_audioPassthrough() as object
    p = PlaybackCaps_probe()
    return {
        passthrough_codecs: p.passthroughAudio
        spatializer_enabled: false
        max_channels: p.audioChannels
        entries: []
    }
end function

function PlaybackCaps_subtitles(kind = "" as string) as object
    ' The Roku Video node renders WebVTT/SRT sidecars only; bitmap and ASS styling need a burn-in.
    ' embedded_text stays false beside original_http's native_embedded entry, which is the whole
    ' claim (one container, one codec; silo-roku spec 9.7).
    out = {
        sidecar_text: true
        embedded_text: false
        ass_styling: false
        embedded_bitmap: false
        sidecar_bitmap: false
        font_attachments: false
    }
    if kind = "original" and PlaybackCaps_nativeSubtitlesNegotiable() then out.native_embedded = [PlaybackCaps_nativeEmbedded()]
    return out
end function

' One delivery class. No max_channels: the Roku downmixes or passes through by itself, and a
' channel ceiling here would make the server refuse direct play of a 5.1 file on a stereo TV.
function PlaybackCaps_delivery(containers as object, features as object, kind = "original" as string) as object
    p = PlaybackCaps_probe()
    ceilings = PlaybackCaps_serverHas("codec_channel_ceilings_v1")
    audioCodecs = PlaybackCaps_declaredAudio(p.codecsAudio, ceilings)
    passthrough = PlaybackCaps_declaredAudio(p.passthroughAudio, ceilings)
    videoCodecs = p.codecsVideo
    hdr = PlaybackCaps_hdrDetails()
    claims = []
    if kind = "hls" and PlaybackCaps_tsCopyNegotiable() then
        ' MPEG-TS copy lane (hls_copy_mpegts_v1): remuxes of H.264/HEVC arrive as TS segments with
        ' the audio muxed in, which Roku's spec lists ("video: TS ...; audio: aac, ac3, eac3"), and
        ' transcodes were TS already. Declared from TS probes (PlaybackCaps_probeTs). HDR10 / HLG as
        ' for direct play; no HDR10+ and no Dolby Vision profiles on this lane until a device shows
        ' them surviving TS (the server then strips Dolby Vision to its HDR10 base layer or
        ' transcodes). Implemented, not yet verified on a Roku.
        videoCodecs = ["h264"]
        if p.ts.hevc and PlaybackCaps_has(p.codecsVideo, "hevc") then videoCodecs.Push("hevc")
        audioCodecs = p.ts.audio
        passthrough = p.ts.passthrough
        tsHdr = { hdr10: hdr.hdr10, hdr10_plus: false, hlg: hdr.hlg, dolby_vision_profiles: [] }
        if hdr.hdr10_max_height <> invalid then
            tsHdr.hdr10_max_width = hdr.hdr10_max_width
            tsHdr.hdr10_max_height = hdr.hdr10_max_height
            tsHdr.hdr10_max_frame_rate = hdr.hdr10_max_frame_rate
        end if
        hdr = tsHdr
    else if kind = "hls" then
        ' No MPEG-TS copy on this server. Roku's HLS player does not take audio muxed into fMP4 (CMAF) segments (Roku streaming
        ' specifications: "muxing audio and video not supported for CMAF"), and Silo's HLS remux
        ' copies the video into fMP4 with the audio muxed in, so every server_remux_hls plan
        ' played silent on device (v0.1.12/13). Silo packages MPEG-TS only when it transcodes the
        ' video to H.264, so this delivery declares exactly what Roku can play from it: H.264,
        ' SDR, AAC/MP3. HEVC copies are then impossible over HLS (the server keeps them for
        ' direct play), and anything that needs a server-side change comes as an H.264 TS
        ' transcode with sound. An H.264 remux copy would still be fMP4; PlayerScreen asks the
        ' server for another route when a remux_hls plan arrives (maybeRecoverSilentRemux).
        videoCodecs = ["h264"]
        audioCodecs = []
        for each c in p.codecsAudio
            if c = "aac" or c = "mp3" then audioCodecs.Push(c)
        end for
        passthrough = []
        hdr = { hdr10: false, hdr10_plus: false, hlg: false, dolby_vision_profiles: [] }
    else if kind = "original" then
        ' A Dolby Vision profile 8 file whose DV layer the output cannot take still plays as its
        ' HDR10/HLG base layer through the ordinary HEVC decoder (what Roku does with DV8 content
        ' on a non-DV display), so the server need not strip it into a remux.
        claims.Push("client_dv8_base_layer_fallback_v1")
        ' The Video node switches audio tracks inside a direct-played MKV/MP4 (availableAudioTracks),
        ' so a non-default track chosen on the details page need not force a remux: the server
        ' keeps original_http and names the track in selected_tracks; PlayerScreen applies it.
        claims.Push("client_selected_audio_track_v1")
    end if
    out = {
        enabled: true
        supported_on_device: true
        containers: containers
        video_codecs: videoCodecs
        audio_decode_codecs: audioCodecs
        audio_passthrough_codecs: passthrough
        hdr_details: hdr
        subtitles: PlaybackCaps_subtitles(kind)
        features: features
        transformations: []
        validated_claims: claims
        auth_header_refresh: false
    }
    ' Per-codec ceilings only (never max_channels: that would refuse a 5.1 E-AC-3 original on a
    ' stereo TV), and only for the deliveries silo-roku sends them on.
    byCodec = PlaybackCaps_channelCeilings(kind, audioCodecs, PlaybackCaps_aacStereoCeiling())
    if byCodec <> invalid then out.max_channels_by_codec = byCodec
    return out
end function

' The audio codecs declared from the probe. Roku's CanDecodeAudio answers Opus without saying how
' many channels it plays, and a 7.1 Opus track copied as is can play silently (silo-roku #163 /
' #169), so Opus is declared only to a server that honours per-codec ceilings
' (codec_channel_ceilings_v1), which then gets it capped to stereo (PlaybackCaps_channelCeilings).
function PlaybackCaps_declaredAudio(codecs as dynamic, ceilings as boolean) as object
    out = []
    for each c in Arr_or(codecs)
        if c <> "opus" or ceilings then out.Push(c)
    end for
    return out
end function

' max_channels_by_codec for one delivery, or invalid for none: AAC at 2 on a Roku that cannot
' decode multichannel AAC (original and HLS), Opus at 2 on direct play when it is declared there.
' Lower-case quoted keys (pitfall 15: AA literal keys are lower-cased on a device anyway).
function PlaybackCaps_channelCeilings(kind as string, audioCodecs as dynamic, aacStereo as boolean) as dynamic
    out = {}
    if (kind = "original" or kind = "hls") and aacStereo then out["aac"] = 2
    if kind = "original" and PlaybackCaps_has(Arr_or(audioCodecs), "opus") then out["opus"] = 2
    if out.Count() = 0 then return invalid
    return out
end function

' deliveries.hls.features: hls_copy_mpegts_v1 when the server offers the MPEG-TS copy, and
' hls_variable_substitution_v1 when it offers playlist compaction.
function PlaybackCaps_hlsFeatures() as object
    out = ["hls"]
    if PlaybackCaps_tsCopyNegotiable() then out.Push("hls_copy_mpegts_v1")
    if PlaybackCaps_defineNegotiable() then out.Push("hls_variable_substitution_v1")
    return out
end function

' hls_variable_substitution_v1: the server may compact long media playlists with #EXT-X-DEFINE
' (HLS v8, which Roku plays). Roku refuses a playlist over 4 MiB ("mpr playlist file is too
' large"), which long titles' complete playlists with long signed segment URLs exceed (6.3 MB for
' a 127-minute 4K transcode; 175-204 KB compacted). Asked for only when the server's capabilities
' list it: a server without it rejects unknown delivery features. Adapted from
' Silo-Server/silo-roku, AGPL-3.0 (source/playback/capabilities.bs DEFINE_FEATURE; hardware runs
' 2 and 3, implementation assumption A-16).
function PlaybackCaps_defineNegotiable() as boolean
    return PlaybackCaps_serverHas("hls_variable_substitution_v1")
end function

' client_playback_context block.
function PlaybackCaps_playbackContext() as object
    p = PlaybackCaps_probe()
    hd = PlaybackCaps_hdrDetails()
    sink = "local_output"
    if p.passthroughAudio.Count() > 0 then sink = "passthrough_sink"
    output = {
        hdr_details: hd
        audio_passthrough: PlaybackCaps_audioPassthrough()
        current_sink: sink
        sink_type: "hdmi"
    }
    ' The display block carries the panel's own HDR types with exact evidence when the Roku could
    ' read them (an SDR TV is then a confirmed SDR output). Without GetDisplayProperties the block
    ' is omitted and the server falls back to output.hdr_details.
    if p.display.known then
        output.display = {
            hdr_evidence: "exact"
            hdr_types: hd
        }
    end if
    dl = {
        original_http: PlaybackCaps_delivery(p.containers, [])
        hls: PlaybackCaps_delivery(["m3u8", "hls"], PlaybackCaps_hlsFeatures(), "hls")
    }
    ' Experimental (Settings › Playback): Silo's progressive remux, a fragmented MP4 over HTTP with
    ' the video copied. The planner prefers it to HLS whenever the audio needs converting.
    if Settings_progressiveRemux() then dl.progressive = PlaybackCaps_delivery(["mp4"], [], "progressive")
    return {
        protocol_version: 3
        form_factor: "tv"
        app_version: App_version()
        app_channel: "sideload"
        device: p.device
        output: output
        deliveries: dl
    }
end function

' POST /api/v2/playback/start body. startPosition: invalid = server resume, 0 = start over.
function PlaybackCaps_startBody(installation as string, fileId as string, attemptId as string, startPosition as dynamic, audioTrackId as dynamic, subtitleTrackId as dynamic) as object
    quality = PlaybackCaps_videoQuality(PlaybackCaps_qualityPreference())
    body = {
        protocol_version: 3
        installation_id: installation
        file_id: fileId
        profile_id: m.global.session.profileId
        playback_attempt_id: attemptId
        client_features: PlaybackCaps_clientFeatures()
        quality_preference: quality
        subtitle_fidelity_preference: "compatible"
        metered: false
        progress_persistence: "server"
        client_capabilities: PlaybackCaps_clientCapabilities()
        client_playback_context: PlaybackCaps_playbackContext()
    }
    if startPosition <> invalid and startPosition >= 0 then body.start_position = startPosition
    cap = PlaybackCaps_bandwidthCap()
    if cap > 0 then body.bandwidth_cap_kbps = cap
    if not Str_isEmpty(audioTrackId) then body.audio_track_id = audioTrackId
    if not Str_isEmpty(subtitleTrackId) then body.subtitle_track_id = subtitleTrackId
    return body
end function

' POST /api/v2/playback/{session}/replan body for a quality or output change. The replan replaces
' the session's cap (the server copies bandwidth_cap_kbps from every replan), so it is sent again.
function PlaybackCaps_replanBody(installation as string, attemptId as string, plan as object, operation as string, qualityPreference as string, positionSeconds as float, selectedTracks as object, failure = invalid as dynamic) as object
    di = CreateObject("roDeviceInfo")
    body = {
        protocol_version: 3
        installation_id: installation
        client_features: PlaybackCaps_clientFeatures()
        operation: operation
        playback_attempt_id: attemptId
        replan_request_id: di.GetRandomUUID()
        failed_plan_id: Str_orEmpty(plan.plan_id)
        plan_attempt_id: di.GetRandomUUID()
        plan_attempt_key: Str_orEmpty(plan.plan_attempt_key)
        attempted_plan_keys: [Str_orEmpty(plan.plan_attempt_key)]
        attempt_count: 1
        quality_preference: PlaybackCaps_videoQuality(qualityPreference)
        position_seconds: positionSeconds
        metered: false
        selected_tracks: selectedTracks
        client_capabilities: PlaybackCaps_clientCapabilities()
        client_playback_context: PlaybackCaps_playbackContext()
    }
    ' A rung picked in the player's Quality menu sends its own bitrate (Silo Android #1208).
    cap = PlaybackCaps_pickedCap(m.pickedCap, PlaybackCaps_videoQuality(qualityPreference), Str_orEmpty(m.fileId), PlaybackCaps_bandwidthCap())
    if cap > 0 then body.bandwidth_cap_kbps = cap
    if failure <> invalid then body.failure = failure
    return body
end function

' The cap a replan sends (Silo Android #1208, as the Apple apps do): the server holds a rung to the
' request's cap and still reports it as the active quality, so a rung picked in the Quality menu
' sends its own bitrate, for as long as that pick is the quality on the file it was picked on
' (seeks, track changes and recovery replans keep it). Auto, a buffering step-down and a recovery
' rung keep the saved cap (PlaybackCaps_bandwidthCap). picked: { label, kbps, fileId } or invalid
' (pure; tests/test_quality_cap.py).
function PlaybackCaps_pickedCap(picked as dynamic, quality as string, fileId as string, savedCap as integer) as integer
    if picked = invalid or Type(picked) <> "roAssociativeArray" then return savedCap
    if quality = "auto" or Str_orEmpty(picked.label) <> quality or Str_orEmpty(picked.fileId) <> fileId then return savedCap
    kbps = Int(Num_or(picked.kbps, 0))
    if kbps < 100 then return savedCap
    return kbps
end function

' playback.max_bitrate_kbps (the Maximum Bitrate setting; 0 = No limit). The server treats the
' cap as a hard ceiling, and the replan copies it from every request, so it is sent on each start
' and replan whatever the quality preference: an Auto picked in the player keeps the saved cap
' (Android's inPlayerQualityPair), and so does a rung. No limit sends none: the setting is PUT
' as JSON null at profile_device, so a profile-scope cap cannot show through (pitfall 13).
function PlaybackCaps_bandwidthCap() as integer
    cap = Settings_maxBitrateKbps()
    if cap < 100 then return 0
    return cap
end function

' The saved preference as a video quality_preference: playback.preferred_quality (server,
' profile_device scope) with the device pref as fallback, "original" read as Auto.
function PlaybackCaps_qualityPreference() as string
    return Settings_quality()
end function

' videoQualityPreference (PlaybackQualityMenu.kt): trimmed, lower-cased, with "original" and its
' aliases read as Auto. Older servers take "original" to mean never convert, so a video request
' must never send it.
function PlaybackCaps_videoQuality(preference as dynamic) as string
    q = LCase(Str_orEmpty(preference)).Trim()
    if q = "" or q = "original" or q = "source" or q = "max" then return "auto"
    return q
end function

' The HDR block we advertise: the display's types, then the user's choices, as Android TV's
' DolbyVisionPolicy and DisplayHdrProbe apply them:
'  - HDR off (player.hdr_enabled): nothing is HDR; the server tone-maps to SDR.
'  - Dolby Vision off: the DV profiles are dropped so the server serves the HDR10 base layer.
'  - Profile 7 is never declared, whatever the Profile 7 HDR10 Fallback setting says: Roku's
'    Dolby Vision decoder takes profiles 5 and 8 only (Roku media spec; ManavA/silo-roku makes no
'    profile-7 claim either), so a dual-layer file always comes as its HDR10 base layer from the
'    server. The setting stays for Android TV parity and the server-synced cascade.
'  - No dolby_vision_profile_levels: once a client sends any bound the server requires one for
'    every profile and refuses Dolby Vision for files scanned without dv_level whose bitrate is
'    unknown (plan_v3.go dolbyVisionSourceFitsLevelV3). Mapping the HEVC Main 10 level probe to a
'    DV level (5.1 -> 9, 5 -> 7, 4.1 -> 5, as ManavA/silo-roku does) adds no fact a Roku device
'    test has established, so the list stays omitted ("any level") as before.
'  - Force HDR Passthrough: HDR10 / HDR10+ / HLG are declared even when the TV does not report
'    them (Roku's own HDR→SDR conversion then applies). Dolby Vision still needs the display's word.
function PlaybackCaps_hdrDetails() as object
    p = PlaybackCaps_probe()
    d = p.display
    force = Settings_forceHdrPassthrough()
    hdr10 = d.hdr10 or force
    hdr10plus = d.hdr10Plus or force
    hlg = d.hlg or force
    dvProfiles = []
    if d.dolbyVision and Settings_dolbyVision() then
        ' Roku Dolby Vision devices decode profiles 5 and 8 (8.1 HDR10-compatible, 8.4 HLG-compatible).
        dvProfiles = [5, 8]
    end if
    if not Settings_hdrEnabled() then
        hdr10 = false
        hdr10plus = false
        hlg = false
        dvProfiles = []
    end if
    out = {
        hdr10: hdr10
        hdr10_plus: hdr10plus
        hlg: hlg
        dolby_vision_profiles: dvProfiles
    }
    ' HDR10 ceilings are the decoder's (the server only accepts them with hdr10 true): a 4K
    ' decoder takes 3840x2160, a 1080p one 1920x1080, both at 60 fps. No Dolby Vision levels:
    ' Roku does not expose them, and an omitted list means "any level" to the server.
    if hdr10 then
        out.hdr10_max_width = 1920
        out.hdr10_max_height = 1080
        if p.decodes4K or p.maxResolution = "2160p" then
            out.hdr10_max_width = 3840
            out.hdr10_max_height = 2160
        end if
        out.hdr10_max_frame_rate = 60
    end if
    return out
end function

' Validation the Android client performs before handing a plan to the player.
function PlaybackCaps_planProblem(decision as object) as string
    if decision = invalid then return Tx("The server sent an empty playback plan.")
    if decision.protocol_version <> 3 then return Tx("The server answered with an unsupported playback protocol.")
    features = Arr_or(decision.server_features)
    hasPlan = false
    hasNeutral = false
    for each f in features
        if f = "playback_plan_v3" then hasPlan = true
        if f = "neutral_playback_v3_contract_v1" then hasNeutral = true
    end for
    if not hasPlan or not hasNeutral then return Tx("The server's playback contract is not supported.")
    plan = decision.playback_plan
    if plan = invalid then return Tx("The server sent no playback plan.")
    if Str_isEmpty(plan.plan_attempt_key) then return Tx("The playback plan is incomplete.")
    if plan.stream = invalid or Str_isEmpty(plan.stream.url) then return Tx("The playback plan has no stream.")
    if plan.stream.header_refresh = "refresh_endpoint" then return Tx("This stream needs header refresh, which Roku can't do.")
    return ""
end function

' Records on the plan what the decision's server_features say about it, so code that only holds
' the plan can tell: plan_active_quality_v1 makes plan.active_quality authoritative (an absent
' value then means the plan delivers no menu entry; Silo Android #649), and seek_reanchor_v1 there
' (or in the capability document) lets PlayerSeekReanchor move the plan's timeline. Call once per
' decision, before applyPlan.
sub PlaybackCaps_notePlanFeatures(decision as object)
    if decision = invalid or decision.playback_plan = invalid then return
    reports = false
    reanchor = PlaybackCaps_serverHas("seek_reanchor_v1")
    for each f in Arr_or(decision.server_features)
        if f = "plan_active_quality_v1" then reports = true
        if f = "seek_reanchor_v1" then reanchor = true
    end for
    decision.playback_plan.siku_reports_active_quality = reports
    decision.playback_plan.siku_seek_reanchor = reanchor
end sub

' ---------- Diagnostics ----------

' One line for the debug console (telnet 8085), printed once per start/replan:
' what we declared, what we asked for, and what the server decided.
function PlaybackCaps_diagLine(body as object, plan as object) as string
    if body = invalid then body = {}
    p = PlaybackCaps_probe()
    hd = PlaybackCaps_hdrDetails()
    dvs = []
    for each pr in Arr_or(hd.dolby_vision_profiles)
        dvs.Push(PlaybackCaps_str(pr))
    end for
    decode = []
    for each k in p.audioDecodeInfo
        decode.Push(k + "=" + PlaybackCaps_str(p.audioDecodeInfo[k]))
    end for
    vdec = []
    for each e in p.videoDecode
        frame = "size?"
        if e.max_height <> invalid then frame = PlaybackCaps_str(e.max_width) + "x" + PlaybackCaps_str(e.max_height) + "p" + PlaybackCaps_str(e.max_frame_rate)
        vdec.Push(e.codec + ":" + PlaybackCaps_join(e.profiles, "/") + "@" + PlaybackCaps_join(e.levels, "/") + " " + frame + " " + PlaybackCaps_join(e.bit_depths, "/") + "bit")
    end for
    caps = "res=" + p.maxResolution + " 4kdec=" + PlaybackCaps_str(p.decodes4K) + " mode=" + p.videoMode + " fps=" + PlaybackCaps_str(p.outputFps) + " type=" + p.displayType + " ui=" + p.uiResolution
    caps = caps + " video=" + PlaybackCaps_join(p.codecsVideo) + " decoders=[" + PlaybackCaps_join(vdec, "; ") + "] audio=" + PlaybackCaps_join(p.codecsAudio)
    caps = caps + " passthru=" + PlaybackCaps_join(p.passthroughAudio) + " surround=" + PlaybackCaps_join(p.surroundAudio)
    ' aac6: the box decodes 5.1 AAC; aaccap: max_channels_by_codec {aac: 2} sent (codec_channel_ceilings_v1).
    caps = caps + " aac6=" + PlaybackCaps_str(PlaybackCaps_truthy(p.multichannelAac)) + " aaccap=" + PlaybackCaps_str(PlaybackCaps_aacStereoCeiling())
    ' opus: probed no | held (no codec_channel_ceilings_v1) | stereo (declared, capped at 2 on direct play).
    opusState = "no"
    if PlaybackCaps_has(p.codecsAudio, "opus") then
        opusState = "held"
        if PlaybackCaps_serverHas("codec_channel_ceilings_v1") then opusState = "stereo"
    end if
    caps = caps + " opus=" + opusState
    caps = caps + " out=" + p.audioOutput + " decodeinfo=" + PlaybackCaps_join(decode)
    caps = caps + " forcedolby=" + PlaybackCaps_str(p.forcedDolby) + " forcehdr=" + PlaybackCaps_str(Settings_forceHdrPassthrough()) + " progressive=" + PlaybackCaps_str(Settings_progressiveRemux())
    ' The MPEG-TS copy lane: offered by the server (tscopy=), and what the TS probes found.
    tsv = "h264"
    if p.ts.hevc then tsv = "h264,hevc"
    caps = caps + " tscopy=" + PlaybackCaps_str(PlaybackCaps_tsCopyNegotiable()) + " tsvideo=" + tsv + " tsaudio=" + PlaybackCaps_join(p.ts.audio) + " tspassthru=" + PlaybackCaps_join(p.ts.passthrough) + " define=" + PlaybackCaps_str(PlaybackCaps_defineNegotiable())
    ' Subtitles from the stream: every embedded text track as an HLS rendition (allrend=), and an
    ' MKV original's own text tracks drawn by Roku (nativesubs=), each only when the server offers it.
    caps = caps + " allrend=" + PlaybackCaps_str(PlaybackCaps_allRenditionsNegotiable()) + " nativesubs=" + PlaybackCaps_str(PlaybackCaps_nativeSubtitlesNegotiable())
    caps = caps + " display=" + PlaybackCaps_str(p.display.known) + " hdr10=" + PlaybackCaps_str(hd.hdr10) + " hdr10+=" + PlaybackCaps_str(hd.hdr10_plus) + " hlg=" + PlaybackCaps_str(hd.hlg) + " dv=" + PlaybackCaps_join(dvs)
    ' Raw display report and model, so a missing Dolby Vision or HDR flag can be traced on device.
    di = CreateObject("roDeviceInfo")
    rawDisplay = "-"
    try
        ' Only scalar fields: the AA also carries the EDID as a roByteArray, which FormatJson rejects.
        raw = di.GetDisplayProperties()
        if raw <> invalid and Type(raw) = "roAssociativeArray" then
            flat = {}
            for each k in raw
                t = Type(raw[k])
                if t = "roBoolean" or t = "Boolean" or t = "roInt" or t = "roInteger" or t = "Integer" or t = "roFloat" or t = "Float" or t = "roString" or t = "String" then flat[k] = raw[k]
            end for
            rawDisplay = FormatJson(flat)
        end if
    catch e
        rawDisplay = "-" ' e: older firmware without GetDisplayProperties
        if e = invalid then rawDisplay = "-"
    end try
    caps = caps + " model=" + PlaybackCaps_str(di.GetModel()) + " displayprops=" + rawDisplay
    if hd.hdr10_max_height <> invalid then caps = caps + " hdr10max=" + PlaybackCaps_str(hd.hdr10_max_width) + "x" + PlaybackCaps_str(hd.hdr10_max_height) + "p" + PlaybackCaps_str(hd.hdr10_max_frame_rate)
    req = "quality=" + Str_orEmpty(body.quality_preference) + " cap=" + PlaybackCaps_str(body.bandwidth_cap_kbps) + " metered=" + PlaybackCaps_str(body.metered)
    if not Str_isEmpty(body.operation) then req = req + " op=" + body.operation
    req = req + " audio_req=" + Str_orEmpty(body.audio_track_id) + " sub_req=" + Str_orEmpty(body.subtitle_track_id)
    ' Buffering quality: the estimate sent (and its source), the learned-limit instruction.
    req = req + " est=" + PlaybackCaps_str(body.bandwidth_estimate_kbps) + "/" + Str_orEmpty(body.bandwidth_estimate_source) + " ll=" + Str_orEmpty(body.learned_limit)
    dec = "none"
    if plan <> invalid then
        dec = "delivery=" + Str_orEmpty(plan.delivery) + " reason=" + Str_orEmpty(plan.decision_reason)
        if plan.selected_tracks <> invalid and plan.selected_tracks.audio <> invalid then dec = dec + " sel_audio=" + PlaybackCaps_str(plan.selected_tracks.audio.index)
        if plan.subtitle <> invalid then dec = dec + " sub_mode=" + Str_orEmpty(plan.subtitle.mode)
        hr = PlaybackCaps_hlsRendition(plan)
        if hr <> invalid then
            if hr.problem = true then dec = dec + " sub_hls=invalid" else dec = dec + " sub_hls=" + hr.group_id + ":" + hr.name
        end if
        ' sub_native=: the plan's own subtitle as the MKV's track Roku draws (mkv/<id>); sub_rows=
        ' the inventory as renditions / native-selectable rows / rows no route can show.
        nat = PlaybackCaps_nativeSubtitleName(plan)
        if nat <> "" then dec = dec + " sub_native=" + nat
        if plan.subtitle <> invalid and Type(plan.subtitle) = "roAssociativeArray" then
            nRend = 0
            nNative = 0
            nUnplayable = 0
            subRows = Arr_or(plan.subtitle.inventory)
            for ri = 0 to subRows.Count() - 1
                row = subRows[ri]
                if PlaybackCaps_rowRendition(plan, row) <> invalid then nRend = nRend + 1
                if PlaybackCaps_nativeRowName(plan, row) <> "" then nNative = nNative + 1
                if Tracks_subtitleUnplayable(row) then nUnplayable = nUnplayable + 1
            end for
            if nRend + nNative + nUnplayable > 0 then dec = dec + " sub_rows=rend:" + nRend.ToStr() + ",native:" + nNative.ToStr() + ",unplayable:" + nUnplayable.ToStr()
        end if
        ' active_q: the menu entry the server says the plan delivers ("none" = none, "?" = not reported).
        aq = "?"
        if plan.siku_reports_active_quality = true then
            aq = Str_orEmpty(plan.active_quality)
            if aq = "" then aq = "none"
        end if
        dec = dec + " active_q=" + aq
        if plan.bandwidth_limit <> invalid and Type(plan.bandwidth_limit) = "roAssociativeArray" then dec = dec + " learned_limit=" + PlaybackCaps_str(plan.bandwidth_limit.kbps)
        r = plan.effective_recipe
        if r <> invalid then
            dec = dec + " recipe=" + Str_orEmpty(r.video_codec) + " " + PlaybackCaps_str(r.width) + "x" + PlaybackCaps_str(r.height) + " " + Str_orEmpty(r.dynamic_range)
            dec = dec + " " + Str_orEmpty(r.audio_codec) + " " + PlaybackCaps_str(r.audio_channels) + "ch " + PlaybackCaps_str(r.bitrate_kbps) + "kbps"
        end if
        ' seg=: the HLS segment container ("mpegts" on the TS copy lane, "-" when the server names
        ' none: fMP4 for a remux, TS for a transcode); vse=: the fMP4 sample entry (hvc1/dvh1).
        seg = "-"
        vse = "-"
        if r <> invalid then
            if Str_orEmpty(r.segment_container) <> "" then seg = Str_orEmpty(r.segment_container)
            if Str_orEmpty(r.video_sample_entry) <> "" then vse = Str_orEmpty(r.video_sample_entry)
        end if
        dec = dec + " seg=" + seg + " vse=" + vse
        ' The timeline: offset, and whether the player may seek anywhere (reanchor= the server
        ' moves it with seek_reanchor replans when it may not).
        tl = plan.timeline
        if tl <> invalid and Type(tl) = "roAssociativeArray" then
            dec = dec + " tl_offset=" + PlaybackCaps_str(Num_or(tl.timeline_offset_seconds, 0)) + " seek_any=" + PlaybackCaps_str(tl.can_seek_anywhere)
        end if
        dec = dec + " reanchor=" + PlaybackCaps_str(PlaybackCaps_truthy(plan.siku_seek_reanchor))
        s = plan.source
        if s <> invalid then
            dec = dec + " source=" + Str_orEmpty(s.video_codec) + " " + PlaybackCaps_str(s.width) + "x" + PlaybackCaps_str(s.height) + " " + Str_orEmpty(s.dynamic_range)
            if s.dolby_vision_profile <> invalid then dec = dec + " dv" + PlaybackCaps_str(s.dolby_vision_profile)
            dec = dec + " " + Str_orEmpty(s.audio_codec) + " " + PlaybackCaps_str(s.audio_channels) + "ch " + Str_orEmpty(s.container)
        end if
        warns = []
        for each w in Arr_or(plan.degradation_warnings)
            if w <> invalid and not Str_isEmpty(w.code) then warns.Push(w.code)
        end for
        if warns.Count() > 0 then dec = dec + " warnings=" + PlaybackCaps_join(warns)
    end if
    return "[siku-playback] caps: " + caps + " | request: " + req + " | plan: " + dec
end function

function PlaybackCaps_join(items as object, sep = "," as string) as string
    out = ""
    for each it in items
        s = PlaybackCaps_str(it)
        if s <> "" then
            if out <> "" then out = out + sep
            out = out + s
        end if
    end for
    if out = "" then return "-"
    return out
end function

' ---------- Labels for the player's info panel (TvPlayerHud / TvSubtitleChoiceLabels) ----------

' "Direct Play" / "Remux" / "Transcode" from playback_plan.delivery.
function PlaybackCaps_deliveryLabel(delivery as dynamic) as string
    d = LCase(Str_orEmpty(delivery))
    if d = "" then return ""
    if d = "original_http" then return Tx("Direct Play")
    if Instr(1, d, "transcode") > 0 then return Tx("Transcode")
    if Instr(1, d, "remux") > 0 then return Tx("Remux")
    return d
end function

' Media3 codec ids / server codec names → the short names users know.
function PlaybackCaps_videoCodecLabel(codec as dynamic) as string
    c = LCase(Str_orEmpty(codec)).Trim()
    if c = "" then return ""
    if c = "h264" or c = "avc" or Left(c, 3) = "avc" then return "H.264"
    if c = "hevc" or c = "h265" or Left(c, 3) = "hev" or Left(c, 3) = "hvc" then return "HEVC"
    if Left(c, 3) = "dvh" or Left(c, 3) = "dva" or c = "dolby_vision" then return "Dolby Vision"
    if c = "av1" or Left(c, 4) = "av01" then return "AV1"
    if c = "vp9" or Left(c, 4) = "vp09" then return "VP9"
    if c = "vp8" then return "VP8"
    if c = "mpeg4" or Left(c, 4) = "mp4v" then return "MPEG-4"
    if c = "mpeg2" or c = "mpeg2video" then return "MPEG-2"
    return UCase(c)
end function

function PlaybackCaps_audioCodecLabel(codec as dynamic) as string
    c = LCase(Str_orEmpty(codec)).Trim()
    if c = "" then return ""
    if c = "aac" or c = "mp4a" or c = "mp4a-latm" then return "AAC"
    if c = "ac3" then return "AC3"
    if c = "eac3" then return "E-AC3"
    if c = "eac3-joc" then return "Atmos"
    if c = "truehd" or c = "true-hd" then return "TrueHD"
    if c = "dts" or c = "vnd.dts" then return "DTS"
    if c = "dts-hd" or c = "dts.hd" or c = "dtshd" then return "DTS-HD"
    if c = "opus" then return "Opus"
    if c = "flac" then return "FLAC"
    if c = "mp3" or c = "mpeg" or c = "mpeg-l2" then return "MP3"
    if c = "vorbis" then return "Vorbis"
    if c = "pcm" or c = "raw" or c = "wav" or Left(c, 3) = "pcm" then return "PCM"
    return UCase(c)
end function

' Channel count (and the server's layout, when it names Atmos) → "Stereo", "5.1", "7.1 Atmos".
function PlaybackCaps_channelsLabel(channels as dynamic, layout as dynamic) as string
    n = Int(Num_or(channels, 0))
    l = LCase(Str_orEmpty(layout))
    label = ""
    if n = 1 then
        label = Tx("Mono")
    else if n = 2 then
        label = Tx("Stereo")
    else if n = 6 then
        label = "5.1"
    else if n = 8 then
        label = "7.1"
    else if n > 0 then
        label = n.ToStr() + "ch"
    else if l = "stereo" then
        label = Tx("Stereo")
    else if l = "mono" then
        label = Tx("Mono")
    else if l <> "" then
        label = l
    end if
    if Instr(1, l, "atmos") > 0 or Instr(1, l, "joc") > 0 then label = Str_joinDots([label, "Atmos"], " ")
    return label
end function

' "Dolby Vision" / "HDR10+" / "HDR10" / "HLG" / "SDR" from a dynamic_range string (loose case).
function PlaybackCaps_rangeLabel(range as dynamic) as string
    r = LCase(Str_orEmpty(range)).Trim()
    if r = "" then return ""
    if r = "dolby_vision" or r = "dolbyvision" or r = "dv" then return "Dolby Vision"
    if r = "hdr10_plus" or r = "hdr10+" or r = "hdr10plus" then return "HDR10+"
    if r = "hdr10" or r = "hdr" then return "HDR10"
    if r = "hlg" then return "HLG"
    if r = "sdr" then return "SDR"
    return UCase(r)
end function

' "4K" / "1080p" / "720p" from a frame; the Android facts row says "4K" for 2160 lines.
function PlaybackCaps_resolutionLabel(width as dynamic, height as dynamic) as string
    h = Int(Num_or(height, 0))
    w = Int(Num_or(width, 0))
    if h <= 0 and w <= 0 then return ""
    if h >= 2000 or w >= 3800 then return "4K"
    if h >= 1000 or w >= 1900 then return "1080p"
    if h >= 700 or w >= 1200 then return "720p"
    if h > 0 then return h.ToStr() + "p"
    return w.ToStr() + "w"
end function

function PlaybackCaps_has(arr as object, value as string) as boolean
    for each v in arr
        if v = value then return true
    end for
    return false
end function
