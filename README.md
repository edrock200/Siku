# Siku

> [!IMPORTANT]
> **Siku is retired and gets no more updates.** Silo now has its own official Roku app: please use [Silo for Roku](https://github.com/Silo-Server/silo-roku) instead ([download](https://github.com/Silo-Server/silo-roku/releases) · [install guide](https://github.com/Silo-Server/silo-roku/blob/main/docs/sideloading.md)). It is still a pre-release, so you sideload it as you did Siku, and it replaces Siku on your Roku.
>
> The last version, [v0.41.0](https://github.com/edrock200/Siku/releases/tag/v0.41.0), stays available, but it will not be fixed if a future Silo server update breaks it. Everything below describes Siku as it was.

**Siku is a Roku client for [Silo](https://github.com/Silo-Server/silo-server), the self-hosted media server.**

Siku brings your Silo library to Roku TVs and streaming players. It is a port of the official [Silo Android TV client](https://github.com/Silo-Server/silo-android) to Roku SceneGraph and BrightScript, and aims to look, feel and behave like it on a 10-foot, remote-driven screen.

> **Status:** alpha. Siku installs and runs on a real Roku against a real Silo server: sign-in, Home, browsing, detail pages, Settings, video playback, resume, progress sync, Up Next, Skip Intro and automatic subtitles work on device. Subtitle tools, audiobooks and music have been exercised only in a simulator so far. The checklist below tracks progress.
>
> **Want to try it?** Jump to [Install on your Roku](#install-on-your-roku-side-load).
>
> Siku is an independent community project. It is not made or endorsed by Silo Media L.L.C. "Silo" is a trademark of Silo Media L.L.C. and is used here only to say what Siku connects to.

---

## Planned features (v1)

| Area | Feature | Status |
|---|---|:---:|
| Connect | Enter a server address (Advanced: HTTPS/HTTP and port), remember several servers each with its own sign-in, Sign Out or Sign Out & Remove Server, choose phone or password sign-in at setup (new in 0.1.31) | 🟡 simulator-tested, needs device testing |
| Connect | Find servers on this network (mDNS), with an identity check before connecting (new in 0.1.24) | 🟡 simulator-tested, needs device testing |
| Sign in | Username and password | ✅ |
| Sign in | Sign in with a code or QR from your phone (device sign-in) | ✅ |
| Profiles | Profile picker, PIN-protected profiles, switch profile | ✅ |
| Navigation | Top bar like Android TV: Home, media tabs (Movies, Shows, Music, Audiobooks), For You, Calendar, Search, Profile | ✅ |
| Home | Hero banner plus server-defined rows: Continue Watching, Next Up, Recently Added | ✅ |
| Browse | Library grids with sort and filters, collections, A‑Z rail; audiobook Authors / Series groups; music Genres | ✅ |
| Detail | Movies, series (seasons and episodes), episodes, cast, person pages; the running time falls back to the file's measured length when the server stores none (0.1.44) | ✅ |
| Discover | Search, For You (Watchlist and Favorites), release Calendar | ✅ |
| Discover | DIGITAL and PHYSICAL tags on Calendar movies, an X beside the search box that clears it and reopens the keyboard (new in 0.1.38) | 🟡 simulator-tested, needs device testing |
| Phone | Phone hand-off uses the Roku's own home-network address for the server; Rokus signed in with older Siku builds are found by phones on other addresses (new in 0.1.28) | 🟡 simulator-tested, needs device testing |
| Home | "Explore all" at the end of every row (20-title rows on newer servers), show artwork for episodes, honest Mark as Watched errors (new in 0.1.27) | 🟡 simulator-tested, needs device testing |
| Quality | Full code review fixes in 0.1.26: compile fix for title pages and the player on a Roku, library filters, frozen player, staying signed in, phone sign-out | 🟡 simulator-tested, needs device testing |
| Playback | Direct Play or Transcode chosen by the server from the Roku's real capabilities (4K, Dolby Vision, HDR10/HDR10+/HLG, surround passthrough) | ✅ (the lighter MPEG-TS copy route on servers from Oct 26, 2026 is new in 0.1.24 and needs device testing; Settings › Playback › Experimental: MPEG-TS Copy turns it off; [details](docs/upstream/silo-server-roku-hls-audio.md)) |
| Playback | Resume, progress sync, mark watched, Skip Intro, Up Next, audio and version selection, automatic subtitles from your Off / Auto / Always setting | ✅ |
| Playback | Up Next with artwork and an On Deck row; Resolution / Maximum Bitrate settings; lower quality when buffering (automatically, ask first or never) and a connection speed test | 🟡 needs device testing |
| Detail | Trailers & More row and a Trailer button next to Play: the server's trailers and extras play in Siku; YouTube trailers open the YouTube channel, or show a link and QR code | 🟡 needs device testing (YouTube hand-off) |
| Detail | Optional theme music, "Translated by AI" marks | 🟡 needs device testing |
| Playback | Reconnects after a network drop, keeps your place more reliably, Up Next after the last credits, steadier subtitle switching, "Loading subtitles…", 5.1 instead of stereo on more Rokus (new in 0.1.31) | 🟡 needs device testing |
| Platform | Deep links from Roku search play at once; crash notice and Settings › Diagnostics; lower memory use; phone pairing optional (new in 0.1.31) | 🟡 needs device testing |
| Browse | Dates on real Rokus, calendar time zones, more library filters, Requests follows the server's Discover layout (new in 0.1.31) | 🟡 needs device testing |
| Browse | Movie box sets (box set page, Search, a movie's set row; library grids list the movies again since 0.1.37, Silo #796) and the new focus look (new in 0.1.33) | 🟡 simulator-tested, needs device testing |
| Playback | Embedded subtitles from the stream, switched without a restart; unsupported subtitles listed but not offered; accurate far seeks on copy remuxes (new in 0.1.33) | 🟡 needs device testing |
| Detail | Back from a chain of "More Like This" picks returns to where the chain started in one press (new in 0.1.30) | 🟡 simulator-tested, needs device testing |
| Phone | Control Siku from Silo's phone app (cast button or Profile › Connect a Phone QR code), and sign Siku in from the phone | 🟡 needs device testing |
| Playback | Roku voice commands while watching or listening: pause, resume, stop, fast forward, rewind, skip by a spoken amount (new in 0.1.25) | 🟡 simulator-tested, needs device testing |
| Home | Opens instantly from the rows saved last time, then refreshes from the server (new in 0.1.25) | 🟡 simulator-tested, needs device testing (does the saved copy survive a restart) |
| Playback | Automatic recovery (another route, lower quality on Auto), numbered errors reported to the server (new in 0.1.24, [codes](docs/playback-errors.md)) | 🟡 simulator-tested, needs device testing |
| Accessibility | Roku screen reader reads buttons, tabs, settings, PIN pad, profiles and the player panel (0.1.25); low-memory handling; launch timing beacons (new in 0.1.24) | 🟡 simulator-tested, needs device testing |
| Playback | Seek-bar preview pictures, hold Left/Right to fast-scan, audio and subtitle choices remembered for the whole series | 🟡 needs device testing |
| Profiles | "Who's watching?" at launch (Profile Selection setting), recovery when an administrator changes access; an account with a temporary password is told where to change it (new in 0.1.36) | ✅ simulator, device pending |
| Accounts | Several accounts per server with Change Account, Sign Out of one account, "Sign in again" for expired ones (new in 0.1.39); the show's page lands on the next episode after you finish one, and Continue Watching keeps its highlight (new in 0.1.39) | 🟡 simulator-tested, needs device testing |
| Requests / Detail | Remove a failed request that delivered nothing, after a confirmation (on servers that support it); "Translating description…" on episode cards while the shown season is auto-translated, then "Translated by AI" (new in 0.1.42) | 🟡 simulator-tested, needs device testing |
| Cards | Silo's profile badges on posters, wide cards and episode stills, episodes left on started shows; audiobooks pick up after the server drops the session (new in 0.1.41) | 🟡 simulator-tested, needs device testing |
| Phone | Sign in several accounts, on one server or several, from one phone session on the server screen (up to 6); with more than one, Siku opens the first account's profiles with Change account over them (new in 0.1.40) | 🟡 simulator-tested, needs device testing (with Silo's phone app and an HTTPS server) |
| Home | The banner's text title waits up to 0.7 s for the show's logo instead of flashing first (new in 0.1.40) | 🟡 needs device testing |
| Settings | Spoilers (hide unwatched episodes' pictures and descriptions), hidden libraries, remembered sort and filters | ✅ simulator, device pending |
| Settings | Android TV's General, Playback, Subtitles and Server pages (quality and bandwidth, Dolby Vision, skip intro/credits, auto-play, home sections, cards), synced with your Silo profile | ✅ |
| Audio | Audiobooks (chapters, parts, resume, sleep timer) and music albums/artists with a now-playing screen | 🟡 needs device testing; music waits on server support |
| Requests | Request movies and series, track their status, cancel a pending request, remove a failed one (0.1.42) (when the server enables it; approving and declining stay in the server's web admin) | ✅ |
| Subtitles | Display and selection of SRT/WebVTT tracks, automatic choice from the profile's preference | ✅ |
| Subtitles | Search and download from providers, AI translate/transcribe (started from the playhead, v0.1.29), sync to audio, subtitle delay (server-gated) | 🟡 needs device testing |
| Subtitles | AI translation lines shown as they stream in over the playback control socket, then the saved track (Roku OS 16 and servers that offer it; new in 0.1.43) | 🟡 simulator-tested, needs device testing |
| Subtitles | AI progress names the job (Transcribing / Transcribing and translating / Translating); untagged audio is transcribed only (new in 0.1.47) | 🟡 host-tested, needs device testing |
| Playback | Still Watching count starts over when you pause, seek, skip, scrub or use voice/phone remote (Silo Android #876; new in 0.2.0) | 🟡 simulator-tested, needs device testing |
| Profiles | Manage profiles from "Who's watching?": rename, set or remove a PIN, Kids on/off, delete (not the primary), add (Silo Android TV parity; new in 0.3.0) | 🟡 simulator-tested, needs device testing (typing names, German/French fit) |
| Profiles | Silo's farm pictures (animals, farmers, harvest, buildings, machines) on New Profile and Edit Profile, when the server offers them (new in 0.29.0) | 🟡 simulator-tested, needs device testing |
| Detail | Edition button with Version Auto staying inside the chosen edition, opening on the last-watched edition; keyline watch-progress bars visible on bright artwork (Silo Android #899/#902, silo-roku 7bb02a9; new in 0.4.0) | 🟡 simulator-tested, needs device testing |
| Cards | Badges and the episode watched check on wide cards follow the Poster Size setting (Silo Android #912; new in 0.5.0) | 🟡 simulator-tested, needs device testing |
| Library | Web-client sort options (Silo Android #843, silo-roku d4303e5), grouped counts (#916), no Explore all on whole Continue Watching/Next Up rows, early stream end picks up again (new in 0.6.0) | 🟡 simulator-tested, needs device testing (early end) |
| Detail | Episode cards on series pages follow Poster Size (Android TV `tvEpisodeCardWidth().cardScaled()`; new in 0.7.0) | 🟡 simulator-tested, needs device testing (focus lift at Large) |
| Player | Coloured seek-bar bands for every intro/recap/credits/preview, Left/Right seek from a focused Skip button; Specials listed first (Silo Android #928/#929/#933/#934, silo-roku 42249ca/a41d106; new in 0.8.0) | 🟡 simulator-tested, needs device testing (hold-seek from the pill) |
| Settings | 17 interface languages (adds Dutch, Italian, Polish, Turkish, Swedish, Danish, Norwegian, Finnish, Czech, Croatian, Russian, Ukrainian; CLDR plural forms; Cyrillic in the fonts; new in 0.9.0) | 🟡 simulator-tested, needs device testing (text fit, Cyrillic rendering) |
| Detail | Pages draw from the picked card at once; WAV audiobooks declared; long profile names wrap (Silo Android #707/#965/#971; new in 0.10.0) | 🟡 simulator-tested, needs device testing (WAV sound) |
| Audiobooks | Full-screen audiobook page (progress ring, Chapters, Finished, About), cover-coloured player with drifting background, cleaned book titles (Silo Android #975; new in 0.11.0) | 🟡 simulator-tested, needs device testing (drift smoothness, look on a TV) |
| Home | Rows of collections on Home and library pages, collection backdrops in the hero, empty-collection page (silo-roku #93/#94, silo-server #4410/#4415; new in 0.12.0) | 🟡 simulator-tested, needs device testing (real backdrops, long rows on older models) |
| Home | Collection rows follow Silo Android TV: "by Name" for shared collections, poster hero fallback, no ebook-library collections, per-card checks, scoped opening (Silo Android #979; new in 0.13.0) | 🟡 simulator-tested, needs device testing (late library load, long names) |
| Playback | Default edition by name class (standard, theatrical, other) before quality; reconnect window renews only after 20 s of steady playback (Silo Android #996/#993, silo-server #4511; new in 0.14.0) | 🟡 host- and simulator-tested, needs device testing (network cuts) |
| Player | Subtitle search offered only when the server has a provider (GET /subtitles/providers/status, 5 s, keeps the last answer) (Silo Android #608; new in 0.15.0) | 🟡 simulator-tested, needs device testing (real server) |
| Home | Refresh on every return, quiet retries of transient failures, live watch-state updates over the events socket (120 s re-read without it) (Silo Android #1009, silo-roku #102; new in 0.16.0) | 🟡 simulator-tested, needs device testing (events socket over wss, older models) |
| Settings | 30 interface languages: adds Hungarian, Romanian, Slovak, Slovenian, Bulgarian, Catalan, Lithuanian, Latvian, Estonian, Vietnamese, European Portuguese, Indonesian and Malay (Silo catalog 2026.11.20, silo-android 63c898084); phone sign-in drops the "Older phones show …" line (Silo Android #1014, silo-roku #103); smoother hero backdrop fade on dark art (#1015) (new in 0.17.0) | 🟡 simulator-tested, needs device testing (Vietnamese accents and line height, long words in the new languages, hero fade on an OLED) |
| Cards | Top badges stop short of a wide episode-count pill (Silo Android #1287 / #1288, silo-roku #185; new in 0.40.0) | 🟡 simulator-run, needs device testing (a two-digit count with badges on) |
| Subtitles | Auto subtitles rank commentary tracks last; a series signature keeps its role (Silo Android #1305; new in 0.41.0) | 🟢 host-tested |
| Player | Up Next's Exit Playback button with a close icon; pills grow with their label, Keep Watching and Exit Playback share a row when they fit (Silo Android #1046; new in 0.41.0) | 🟡 needs device testing (the simulator never reaches Up Next) |
| Player / Settings | Next episode Auto-play / Ask / Off (`playback.next_up_enabled`; Silo Android #1270; new in 0.39.0) | 🟡 simulator-tested (the setting), needs device testing (an episode ending with Off) |
| Detail | Resume only in the edition it was saved in, a progress fill on the Resume button, the text title when a logo fails (Silo Android #1263, #1267; new in 0.38.0) | 🟡 simulator-tested, needs device testing (fill colours) |
| Setup | Typing Silo's Jellyfin-compatibility address names it and asks for the main Silo address (Silo Android #1256; new in 0.37.0) | 🟡 simulator-tested against the mock, needs a real Silo server with Jellyfin compatibility on |
| Home / Player | "Season N" labels in the interface language; a picked quality sends its own bitrate as the cap; audiobook rows with square covers and a framed hero cover; dropdowns without headings (Silo Android #1242, #1208, #968, #1248; new in 0.36.0) | 🟡 simulator-tested (Home, menus), needs device testing (cover mask and shadow, the quality cap against a real server) |
| Settings | Home Sections saves hidden and reordered rows to the profile on the server (every device follows them), and a layout kept on this Roku before is moved there once (Silo Android #664; new in 0.35.0) | 🟡 simulator-tested against the mock (hide, move, failed and lost saves, import), needs a test against a real server |
| Phone | Leaving a phone-started title with the Roku remote disconnects the phone and hands a lent profile back at once (new in 0.34.0) | 🟡 simulator-tested with the phone tool, needs a test with Silo's phone app |
| Profiles | Allow requests switch on New / Edit Profile; "is now available" watchlist notices; "Original language" audio choice (new in 0.33.0) | 🟡 simulator-tested, needs device testing |
| Profiles | Profile pictures from the server's catalog, in your language, with the 40 farm pictures as a fallback (new in 0.32.0) | 🟡 simulator-tested, needs device testing |
| Playback | Opus audio sent as is only in stereo, and only to servers that honour that limit (new in 0.32.0) | 🟡 needs device testing (an Opus 5.1/7.1 file) |
| Player | Seeking on newer servers' complete copy playlists stays on the Roku and lands exactly (silo-server #5776; new in 0.31.0) | 🟡 simulator-tested, needs device testing (Silo verified the behaviour on an Ultra) |
| Player | Up Next's main button reads "Play Next Up" and widens to fit longer translations (new in 0.30.0) | 🟡 needs device testing (width with a long translation) |
| Detail / Player | Collections a title is in (Also in / preview row), Up Next at the Show Next Up point, slow-link claim only with evidence (Silo Android #1007/#994/#1011; new in 0.18.0) | 🟡 simulator-tested, needs device testing (Up Next timing, stalls) |
| Player | Paused-too-long session end (`paused_timeout_v1`, 410 `playback_session_paused_timeout`) leaves with a notice on every path (Silo Android #1043, silo-roku #107; new in 0.19.0) | 🟡 simulator-tested, needs device testing (real pause past the server limit) |
| Series | Date-labelled sports episodes show their air date instead of SxE (`episode_labels=air_date`, `EpisodeLabel.brs`) (Silo Android #1035; new in 0.20.0) | 🟡 simulator-tested, needs device testing (player, Up Next) |
| Player / Detail | Player track picks saved once they play (direct-play language check), detail page refreshes its tracks after the player, Auto audio readout follows the server's no-conversion swap (silo-roku #110; new in 0.21.0) | 🟡 simulator-tested, needs device testing (Auto readout vs. sel_audio) |
| Player | Skip Recap / Skip Credits timed like Skip Intro: 10 s timer drawn as a fill, Back or a press settles the range, a timed-out pill returns untimed with the controls (Up from the scrubber), one pill at a time, Up Next and the panel hold the timer (`SkipOffer.brs`; silo-roku #108; new in 0.22.0) | 🟡 simulator-tested (debugSkipPill), needs device testing (timer fill, focus as pills appear and time out) |
| Detail | Up from the body and returning to the page land on the hero control last focused (Play, Start Over, Edition, Version, Audio, Subtitles, …) by identity, else Play; Edition hidden falls back to Version for that read; memory per title (`HeroFocus.brs`; Silo Android #1099; new in 0.23.0) | 🟡 simulator-tested, needs device testing (focus during next-up reloads) |
| Home / Library | Episode poster cards lead with the series name over a one-line "S01E02 • title" caption, also read aloud; a title repeating the series is dropped (`Content_episodeCardLabel`; Silo Android #1055; new in 0.24.0) | 🟡 simulator-tested, needs device testing (caption truncation at every card size) |
| Profiles / Player | PIN checks say "wrong PIN" only for a 200 without a token, other refusals show the server's problem (`ProfilePin.brs`); stored and AI subtitles are matched by `stored_subtitle_id` first (new in 0.25.0) | 🟡 simulator-tested (PIN), needs device testing (AI subtitle hand-over on a real server) |
| Detail / Player | Titles opened inside a library (its page, rows, Explore all, or a Home row that names one library) list that library's versions only (`LibraryScope.brs`); copy remuxes Roku joins late under 10 s play on instead of seeking back (`SeekReanchor_startAction`) (new in 0.26.0) | 🟡 simulator-tested (scoping, against the mock), needs device testing (late starts) and a server that keeps versions per library |
| Detail / Player | Editions and Version Auto follow the server's order: the last-watched edition, else the first listed, and the first listed version that fits the quality setting; Continue Watching and Up Next start the same file (`Edition.brs`) (new in 0.27.0) | 🟡 simulator-tested against the mock, needs device testing (starts) |
| Detail | Multi-episode files (S12E15–E16) as one episode: range codes on cards, the Play pill and the episode line, an "N episodes" tag, per-episode description tabs (Up from the actions), a folded episode's "Part of …" link; Up Next and the player's return land on the file's row; planned audio track matched by language when Roku lists fewer tracks (`EpisodeRange.brs`; Silo Android #1098, silo-roku 4a3b767 / d683b00 / f865f45; new in 0.28.0) | 🟡 simulator-tested against the mock, needs a real server with multi-episode files and device testing (audio track pick) |
| Playback | Reliability fixes from two full reviews: one stream change at a time, skips that add up during a seek, Up Next counting down the real time left, Try again where playback stopped, resume never restarting at 0:00, token renewed for the whole title, scrolling player menus (new in 0.3.0) | 🟡 simulator-tested, needs device testing |
| Audiobooks | Skip-interval picker (Android TV parity), resume kept near a book's start and end, paused sessions kept alive, sleep timer fixes, parts that end early restart (new in 0.3.0) | 🟡 simulator-tested, needs device testing |
| Sign in | Sign-out ends the session on the server even with an expired token; a phone handoff no longer signs the TV out; voice dictation in Search and sign-in fields (new in 0.3.0) | 🟡 simulator-tested, needs device testing |
| Settings | Siku in Spanish, German, French and Brazilian Portuguese, following the Roku's language or the profile's App language setting; Home row titles and server errors translated by Silo's catalog keys (new in 0.1.45) | 🟡 simulator-tested, needs device testing (long words on narrow buttons) |
| Profiles | Change Account at start when several accounts are saved and Profile Selection asks; Switch Profile or Add Profile (new-profile form) by profile count; server-first menu header, red Sign Out (new in 0.1.46) | 🟡 simulator-tested, needs device testing (creating a profile) |
| Home | Watched check / episodes-left in a poster's top-right corner, wrapped bottom badge rows clear of the progress bar, preset letter spacing (Silo Android #882; new in 0.1.46) | 🟡 simulator-tested, needs device testing |
| Notifications | Inbox from the profile menu, mark read, mark all read | ✅ |
| Phone | Sign Siku in from Silo's phone app (on the server or sign-in screen) | 🟡 simulator-tested, needs device testing (network discovery) |
| Phone | Remote control from Silo's phone app: find Siku or scan Connect a Phone's code, start a title, play/pause, seek, audio and subtitle tracks, mute, now playing with poster; plays as the phone's profile when it differs | 🟡 simulator-tested, needs device testing (discovery, sockets, encryption) |

Not planned for v1: Watch Party (experimental and off in Android TV release builds), ebooks (also absent from Android TV), and downloads or any offline/local-storage features (Android TV is streaming-only too).

## Install on your Roku (side-load)

**Requirements:** a Silo server that provides the v2 API (`/api/v2/system/info` reports `api_major: 2`). Siku checks this when you connect and says so if the server is too old.

Siku is not in the Roku Channel Store yet. Any Roku can run it as a *developer channel*
("side-loading"). It takes about five minutes and needs a computer, phone or tablet on the same
network as the Roku.

### 1. Turn on developer mode (once per Roku)

1. On the Roku remote press, in order: **Home Home Home, Up Up, Right, Left, Right, Left, Right**.
2. The *Developer Settings* screen opens. Write down the **IP address** it shows
   (for example `192.168.1.50`).
3. Choose **Enable installer and restart**, accept the developer agreement, and set a
   **web server password**. Remember it; you need it every time you install or update.
4. The Roku restarts.

### 2. Download Siku

Open the [latest release](https://github.com/edrock200/Siku/releases/latest) and download the
file named `siku-vX.Y.Z.zip` under **Assets**. Do not unzip it.

### 3. Install it

1. In a browser on the same network, go to `http://<roku-ip>` (the address from step 1, for
   example `http://192.168.1.50`).
2. Sign in with user name **`rokudev`** and the password you set.
3. Click **Upload**, pick the `siku-vX.Y.Z.zip` file, then click **Install** (or
   **Replace** if an older Siku is already installed).
4. Siku launches on the TV. Enter your Silo server's address and sign in.

Siku then appears on the Roku home screen like any other channel.

### Updating

Download the newer zip from [Releases](https://github.com/edrock200/Siku/releases) and repeat
step 3. Your server, sign-in and settings are kept. Each release lists what changed in plain
language.

### Removing

Open `http://<roku-ip>`, sign in, and click **Delete**. Turning developer mode off (enter the
same remote sequence and choose *Disable installer*) also removes it.

### Good to know

- A Roku holds **one** developer channel at a time. Installing another side-loaded app replaces
  Siku.
- The browser page is plain `http`. If your browser warns or redirects to `https`, type the
  `http://` explicitly.
- **"Install failed" or a compile error:** the installer page shows the reason. Please
  [open an issue](https://github.com/edrock200/Siku/issues) with that text and your Roku model.
- **Debug log** (useful for bug reports): run `telnet <roku-ip> 8085` from a computer while
  using Siku and copy what it prints.

Roku's [developer setup guide](https://developer.roku.com/docs/developer-program/getting-started/developer-setup.md)
has screenshots of each step.

## Build

Requirements: Node.js 18+ and `zip`.

```sh
npm install          # installs the BrighterScript compiler used for linting
npm run lint         # validates BrightScript and SceneGraph XML
npm run package      # writes out/siku.zip, ready to side-load
```

To deploy straight to a Roku in developer mode:

```sh
ROKU_IP=192.168.1.50 ROKU_PASSWORD=yourpassword npm run deploy
```

## Project layout

```
manifest                 Channel metadata (title, version, icons, splash)
source/main.brs          Entry point: creates the SceneGraph screen
components/
  MainScene.*            Root scene: navigation stack and app state
  screens/               One component per screen (connect, sign in, home, detail, player…)
  widgets/               Reusable UI: top bar, cards, rows, buttons, dialogs
  tasks/                 Background Task nodes for HTTP calls to the Silo API
  player/                Video player, its on-screen controls, and the capability report sent to the server
  screens/debug/         Diagnostics opened by deep link (stream test, font test)
images/                  Channel icons, splash screen and UI artwork
scripts/                 Packaging and deploy helpers
docs/                    Architecture, API notes, design spec, and requests for the Silo server team
```

## How it works

Siku talks to a Silo server over the **Silo v2 API only** (`/api/v2/...`), the same API the Android TV client uses. It never calls the legacy v1 API, and its network layer rejects any request outside `/api/v2/`. The server owns the library, metadata, transcoding decisions and accounts; Siku displays them and drives playback with Roku's native `Video` node. When playback starts, Siku describes what this Roku and your TV can play (resolution, HEVC/AV1/VP9 with profiles and levels, HDR10/HDR10+/HLG/Dolby Vision, and the audio formats the Roku accepts or passes through) so the server can pick Direct Play, Remux or Transcode.

What that means on a Roku today:

- A file whose video and audio your Roku accepts **direct-plays** untouched, Dolby Vision included.
- A file whose audio your Roku cannot take (for example E-AC3 when the TV only advertises stereo PCM, or TrueHD/DTS) is **transcoded to H.264** with AAC sound. Silo's lighter "keep the video, convert the audio" remux is packaged as fragmented MP4 with the audio muxed in, which Roku plays without sound, so Siku avoids it until the server can package it for Roku. The request to the Silo team is in [`docs/upstream/silo-server-roku-hls-audio.md`](docs/upstream/silo-server-roku-hls-audio.md).
- Subtitles: SRT and WebVTT tracks are shown, and the profile's language and Off/Auto/Always choice turns them on automatically (both confirmed on a real Roku); image subtitles (PGS, VobSub) and styled ASS are listed but cannot be displayed by Roku.

## Troubleshooting playback

- Roku passes Dolby audio through to your TV or receiver; it does not decode it. If the Roku reports
  "stereo" (Settings › Audio › HDMI set to PCM, or a TV that advertises PCM only), Dolby tracks are
  converted. *Settings › Playback › Force Dolby Audio Passthrough* overrides the report; use it only
  if your TV decodes Dolby but does not say so, and turn it off if there is no sound.
- The debug console shows exactly what happened: run `telnet <roku-ip> 8085`, start a video, and
  copy the line beginning `[siku-playback]`. It lists what Siku told the server and what the
  server decided (`plan: delivery=… reason=…`). Please include it in bug reports.
- **YouTube trailers** open the YouTube channel. If the QR code appears instead, check that YouTube is installed and that *Settings › System › Advanced system settings › Control by mobile apps* is not set to Disabled, then copy the `[siku-trailer]` lines from the debug console into a bug report.
- **Lower quality when buffering** (Settings › Playback) prints `buffering …` lines on the debug console; *Reset* under the learned limit undoes a limit Siku learned on a slow connection.
- To test what your Roku's player accepts, open the stream test screen with
  `curl -d '' "http://<roku-ip>:8060/launch/dev?debugScreen=StreamTestScreen"` and play the
  reference streams; results appear on screen and as `[siku-streamtest]` lines.

## Contributing

Issues and pull requests are welcome. If you use Claude Code, the repo ships a `CLAUDE.md` with the
project rules and a `roku-brightscript` skill (`.claude/skills/`) that lists the real-device
pitfalls we have hit and the exact lint, mock-server and simulator commands to verify a change. Read
`docs/ARCHITECTURE.md` first either way.

## References

- Silo server: <https://github.com/Silo-Server/silo-server>
- Silo Android TV client (the design reference; the `androidTvApp` module of <https://github.com/Silo-Server/silo-android>)
- Roku developer documentation: <https://developer.roku.com/docs/developer-program/getting-started/roku-dev-prog.md>

## License

Siku is free software, released under the **GNU Affero General Public License v3.0 or later** (`AGPL-3.0-or-later`). See [LICENSE](LICENSE). It ports logic and UI from the AGPL-3.0 [Silo Android TV client](https://github.com/Silo-Server/silo-android).

The Silo name and logo are trademarks of Silo Media L.L.C. and are not covered by this license. Siku uses its own logo.
