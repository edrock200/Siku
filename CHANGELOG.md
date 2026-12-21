# Changelog

What changed in each version of Siku, in plain language. The newest version is at the top.
Each release on GitHub shows its section from this file.

## v0.41.0

December 21, 2026.

**Changed**
- **Subtitles start on the film, not a commentary:** when Siku turns subtitles on by itself, a commentary track (*Commentary with the director*, *Commentaire*) now comes after every other track in your language, so a film starts on its own dialogue or SDH subtitles. A commentary is still picked when it is the only track in that language, and a series you watch with a commentary keeps it, as in Silo's apps.
- **Up Next says *Exit Playback*:** the Up Next card's button that leaves the player now reads *Exit Playback* with a close icon instead of *Back*. The buttons grow to fit longer translations, and *Keep Watching* and *Exit Playback* sit side by side when both fit.
- **Updated translations** from Silo's latest catalog.

## v0.40.0

December 19, 2026.

**Fixed**
- **Card badges no longer run into the episode count:** on a series poster that shows how many episodes are left, a two-digit count (say *12*) is wider than the watched check, and the badges along the top could run into it. They now stop short of the count, as in Silo's apps.

## v0.39.0

December 18, 2026.

**Changed**
- **Next episode: Auto-play, Ask or Off.** *Settings › Playback › Next episode* replaces the *Auto-Play Next Episode* switch. *Auto-play* counts down and plays the next episode, *Ask* shows the Up Next card without a countdown, and *Off* (on Silo servers that support it) shows no Up Next card at all: when an episode ends, the player simply closes. Shuffles keep playing their own queue.
- **Updated translations** from Silo's latest catalog.

## v0.38.0

December 18, 2026.

**Changed**
- **Resume knows which cut you were watching:** on a movie with several editions (say a theatrical cut and a director's cut), *Resume* is offered only on the edition you stopped in. Pick another edition and the button says *Play* and starts from the beginning.
- **See how far you got:** while a title can be resumed, the *Resume* button fills in to show how much you have already watched.
- Resume now appears only after more than 30 seconds of watching, as in Silo's apps.
- **No more blank titles:** when a title's logo picture can't be loaded, its page shows the title as text instead of leaving the space empty.

## v0.37.0

December 17, 2026.

**Changed**
- **A clearer message for the wrong server address:** if you type the address your Silo server uses for Jellyfin-compatible apps, Siku now says so and asks for your main Silo address, instead of saying the server needs an update. Works with Silo servers that answer this way.
- **Updated translations** from Silo's latest catalog.

## v0.36.0

December 17, 2026.

**Changed**
- **Seasons are called "Season 1", "Season 2"…** on series pages, season buttons, season menus and "Shuffling …" in Up Next, in your language, even when the show's metadata gives a season its own name. Specials stay "Specials".
- **A picked quality really plays at that quality:** choosing a specific quality such as "4K · 40 Mbps" in the player's Quality menu now asks the server for that quality's own bitrate, so your Maximum Bitrate setting no longer holds it lower. Auto still follows your Maximum Bitrate.
- **Audiobooks look like books on Home:** a Home row of audiobooks shows square covers as tall as movie posters, and when the title you focus has no background picture, Home shows its whole cover at the top right instead of a cropped, stretched one.
- **Tidier menus:** the Movies, Series, Music, Audiobooks and For You menus at the top no longer repeat a heading above their list.

## v0.35.0

December 16, 2026.

**Changed**
- **Your Home layout follows your profile everywhere:** the rows you hide or reorder in *Settings › General › Home Sections* are now saved to your profile on the Silo server instead of on this Roku. They apply on every device that profile uses, and your server's administrator sees them too. Changes still save the moment you make them; if one can't be saved, the editor says so and shows the rows the server has.
- **Your old layout comes along:** the first time you open Home after updating, a layout you set on this Roku before is moved to your profile, unless the profile already has one on the server.

## v0.34.0

December 16, 2026.

**Changed**
- **The TV takes over again when you leave a phone-started title:** when your phone started a movie or show on Siku and you leave it with the Roku remote (Back, Close, Stop shuffling, or saying "stop"), Siku now disconnects the phone and, if the phone had lent its profile, goes back to the TV's own profile straight away instead of after a few minutes. Stopping from the phone works as before.

## v0.33.0

December 16, 2026.

**New**
- **"Is now available" notifications:** when a movie or show on your watchlist arrives, your inbox says so ("Glass City is now available"), and opening it takes you to the title. Long names wrap onto a second line instead of being cut off.
- **Allow requests on profiles:** when your Silo server supports it, New Profile and Edit Profile have an *Allow requests* switch, so the account's main profile can stop a profile from browsing and requesting titles that are not in the library. Turning on Child Profile switches it off unless you set it yourself.

**Changed**
- **Audio language "Original language":** the empty audio language choice is now called *Original language*, which is what your server plays when no language is set. The list leads with it, followed by *Use profile setting* and the languages. A choice of "Original language" saved on another device now shows as such instead of as an unknown language.

## v0.32.0

December 15, 2026.

**Changed**
- **Profile pictures come from your server:** New Profile and Edit Profile now show the pictures and categories your Silo server offers, named in your language, so new pictures appear without a Siku update. If the server can't list them, the 40 farm pictures Siku already knows are shown.

**Fixed**
- **The first row of profile pictures shows right away:** the Animals pictures could stay as empty circles until you moved to another category.
- **No more silent Opus audio:** Siku now asks your server to send Opus audio as is only in stereo, and only to servers that understand that limit. A 7.1 Opus track could play without sound before; such files are now converted to a format the Roku plays.

## v0.31.0

December 14, 2026.

**Fixed**
- **Smoother jumps on newer Silo servers when a video is copied as is:** newer servers send the whole copy as one complete list of segments. Siku now jumps around in it directly instead of asking the server to start over, starts it exactly where you asked, and no longer waits an extra moment or starts a few seconds early. Older servers work as before. *(Silo tested this on a Roku Ultra; please tell us how it goes on yours.)*

## v0.30.0

December 14, 2026.

**Changed**
- **Up Next's main button says "Play Next Up":** the button that starts the next episode (or the next pick in a shuffle) now reads "Play Next Up", like Silo's other apps, in every language Siku has. The button widens to fit its label and countdown, so longer translations no longer crowd it. What it does hasn't changed.

## v0.29.0

December 12, 2026.

**New**
- **Farm pictures for profiles:** when your Silo server offers them, New Profile and Edit Profile show Silo's farm pictures above the name: animals, farmers, harvest, buildings and machines. Pick a category, press Down to the pictures and OK to choose one (a check marks it); OK again clears it. A new profile without a picture still shows its initial. Servers without the pictures keep the form as it was.

## v0.28.0

December 6, 2026.

**New**
- **Multi-episode files show as one episode:** when one file holds several episodes (such as S12E15–E16), your server now lists it once. Its card reads "S12E15–E16" with a "2 episodes" tag, and Play and Resume name the whole range. Its page has a tab for each episode, E15 and E16, when their descriptions differ: press Up from the buttons and move between the tabs to read each one. An episode that is part of such a file (opened from search, for example) shows "Part of S12·E15–E16 · …", which opens the file's page, and Up Next and returning from the player land on that file's card.

**Fixed**
- **The audio track you picked plays more often on files played as is:** when Roku lists fewer audio tracks than the file has (it leaves out ones it cannot play), Siku now finds the track your server chose by its language instead of its position, so a Korean film on an English TV no longer starts in the wrong language. Track languages written as three letters (such as "ben" for Bengali) now match the server's two-letter ones, so more of your track picks in the player are remembered.

## v0.27.0

December 4, 2026.

**Changed**
- **Titles open on the edition and version your server recommends:** a movie with several editions now opens on the one you last watched, otherwise the first one your server lists, instead of Siku guessing from the names (such as preferring a "Standard" or "Theatrical" cut). The automatic version is the first one your server lists that fits your quality setting. Continue Watching and Up Next start that same file, so they no longer pick a 4K file the server then has to convert when a version that fits your setting exists.

## v0.26.0

December 3, 2026.

**New**
- **Titles opened inside a library show that library's versions:** when your server is set to keep versions to each library, a movie or show opened from a library, one of its rows, its Explore all page, or a Home row that shows one library (such as "Recently Added in Movies 4K") now lists only that library's versions in Edition and Version, and Auto picks among them. Titles opened from search, collections or Home's own row pages still list every version.

**Fixed**
- **Copied streams that start at the very beginning no longer jump back:** when a copied stream (the server repacking the file without converting it) started near the beginning, Roku begins it up to about 10 seconds in and cannot go further back, so Siku's attempt to seek back did nothing. It now plays on from there, and an early resume that Roku opened too far in starts once more from the beginning. Jumping to a point in the first 10 seconds also starts faster.

## v0.25.0

December 2, 2026.

**Fixed**
- **"That PIN didn't work" only when the PIN was wrong:** if the server refused a profile PIN check for another reason, for example the profile was removed or your account needs a new password, the PIN pad now says what the server reported instead of blaming the PIN.
- **Finished AI subtitles switch on more reliably:** when an AI-made or downloaded subtitle finishes, Siku now finds it by the id the server gives it, so it switches to the new subtitle even when the server lists it differently.

## v0.24.0

From Silo's Android TV app (December 1, 2026).

**Better**
- **Episode posters name their show:** in rows like Recently Added, an episode's poster card now shows the show's name, with the episode number and title on one line underneath (for example "S01E02 • Pilot"), like the Continue Watching cards. Long episode titles are cut short instead of spilling onto a second line, and the screen reader reads the episode line too.

**Fixed**
- **Skip buttons and seeking while paused:** a skip button that had run out of time no longer stays aimed at the old part of the video when you jump straight to another part while paused (Silo's Android TV app fixed the same thing).

**Needs testing on a real Roku:** how the shortened episode line looks on cards of every size.

## v0.23.0

From Silo's Android TV app (November 29, 2026).

**Better**
- **Up goes back to the button you left:** on a movie or show page, pressing Up from the seasons, episodes or anything below brings you back to the button you were on before, such as Start Over, Edition, Audio or Subtitles, instead of always to Play. Coming back to the page does the same. If that button is no longer there, you land on Play.
- On a show page this holds while you move between seasons and the next episode's details load. A different title starts on Play again.

**Needs testing on a real Roku:** where focus lands on a show page while the next episode's details are still loading.

## v0.22.0

From Silo's Roku app (November 28, 2026).

**Better**
- **Skip Recap and Skip Credits work like Skip Intro:** each skip button now shows a filling bar while it waits, and one press skips. It stays up for 10 seconds instead of for as long as that part played, and the time only counts while the video plays.
- **A missed skip button comes back with the controls:** if the time ran out, bring up the controls and the button is there again, above the progress bar, without a timer. Press Up from the progress bar to reach it.
- **Back on a skip button only hides it:** it does nothing else, and that button does not come back for that part of the video, not even if you go back to it. Once you skipped a part, or Siku skipped it for you, its button does not come back either.
- **One skip button at a time:** when an intro sits inside a recap, Skip Intro comes first, then Skip Recap. The Up Next card and the player menu hide the button and pause its timer.
- After "Intro skipped", Watch Intro now also stays up for 10 seconds while the video plays.

**Needs testing on a real Roku:** the timer bar and where the remote's focus goes as buttons appear and time out.

## v0.21.0

From Silo's Roku and Android TV apps (November 25, 2026).

**Better**
- **Track picks made while watching stick:** an audio or subtitle track you pick in the player is kept for the rest of the series (or the movie). When you go back to the title's page it shows that choice, so pressing Play no longer switches back to the track picked there earlier.
- **"Auto" names what your Roku will play:** on a title's page, Auto under Audio now names the track your Roku will actually get. For example, it shows the Dolby Digital Plus 5.1 track when the default is TrueHD, which the Roku would otherwise get converted.

**Needs testing on a real Roku:** that the Auto audio readout matches what plays on a TV or receiver that takes Dolby Digital Plus, and audio switches on files played directly.

## v0.20.0

From Silo's Android TV app (November 24, 2026).

**Better**
- **Sports games show their date:** leagues numbered by year and game (for example "S2026E296") now show each game's date instead, such as "Nov 20, 2026", when your server marks the series that way. You'll see the date on Continue Watching and Home cards, the Home header, the series page (including "Play Nov 20, 2026"), the episode list, the player's title line and Info tab, and Up Next. Games without a date still show their numbers, and other shows are unchanged.

**Needs testing on a real Roku:** the date in the player, Info tab and Up Next, and whether "Play <date>" fits its button in longer languages.

## v0.19.0

From Silo's Android TV and Roku apps (November 23, 2026).

**Better**
- **Paused too long:** when your server stops a video that was left paused too long, Siku now closes the player and says "Playback stopped because it was paused for too long." instead of the administrator message. Your place is kept, so Play continues from there.
- Siku no longer tries to restart a session the server ended this way, from any part of the player: changing subtitles, audio or quality, jumping on the timeline, or recovering from a playback error.
- Translations updated from Silo's latest catalogs.

**Needs testing on a real Roku:** a pause longer than your server's limit, and that the notice is readable (and wraps in German and French) after the player closes.

## v0.18.0

From Silo's Android TV app (November 22, 2026).

**New**
- **See which collections a title is in:** movie and series pages show the collections a title belongs to. In one collection, you see a few of its other titles and an "Explore all" card; in several, an "Also in" row lists each collection. Needs a Silo server that supports it.

**Better**
- **Up Next follows your "Show Next Up" setting** (by default 30 seconds before the end, or only at the end) instead of appearing as soon as the credits start. Skip Credits works as before, and leaving during the closing credits still takes the series page to the next episode.
- **A slow server is no longer remembered as a slow connection:** when playback buffers and Siku lowers the quality, it only tells the server your connection is slow if it actually measured slow downloads.

**Needs testing on a real Roku:** Up Next timing (30 s before the end, "At end", resuming close to the end), a buffering stall on a transcode, and the new collections row's focus.

## v0.17.0

From Silo's apps (November 21, 2026).

**New**
- **13 more languages:** Hungarian, Romanian, Slovak, Slovenian, Bulgarian, Catalan, Lithuanian, Latvian, Estonian, Vietnamese, European Portuguese, Indonesian and Malay. Pick one in Settings › App language, or let Siku follow your Roku's language. Home row titles and server messages are translated too.
- **European Portuguese is its own language:** a profile set to Português (Portugal) now gets it rather than Brazilian Portuguese.

**Better**
- **Phone sign-in shows just the code:** when you sign this TV in from your phone, the confirmation card no longer shows the old "Older phones show … instead" line, matching Silo's other apps.
- **Smoother fades on dark pictures:** the artwork behind titles on Home and detail pages fades out with fewer visible bands.

**Needs testing on a real Roku:** Vietnamese accents in tight labels, long words in the new languages on buttons, and the fade on dark art on an OLED TV.

## v0.16.0

From Silo's Android TV and Roku apps (November 20, 2026).

**Home keeps up with what you watch**
- **Home refreshes whenever you come back to it,** so what you watched or marked on another device shows up right away.
- **Home updates by itself while you're on it** when your server supports it: finish or mark something on your phone or another TV and Home follows within a couple of seconds. Older Rokus and servers check every two minutes instead.
- **A brief network or server hiccup no longer interrupts Home:** it keeps what it was showing and quietly tries again.

**Needs testing on a real Roku:** live updates from another device, Home after the Roku wakes from sleep, and returning to Home on older models.

## v0.15.0

From Silo's Android TV app (November 20, 2026).

**Better**
- **Subtitle search shows only when it can work.** The player's Subtitles panel offers "Search subtitles" only when your server has a subtitle provider set up for your profile, so you no longer get a search that can only come back empty. If the server doesn't answer, or is an older one, the option stays available as before.

**Needs testing on a real Roku:** the Search subtitles row appearing or staying hidden with your server, and a slow network.

## v0.14.0

From Silo's apps and server (November 19, 2026).

**Better**
- **Movies with several editions open on the regular film** when you haven't watched any of them. Siku picks a cut by name first: the standard (or unnamed) edition, then a theatrical one, then any other. Picture quality only decides between cuts of the same kind, so a 4K Extended Cut no longer opens ahead of the regular 1080p film. The edition you last watched still opens first.
- **Better recovery when the connection keeps dropping:** if playback stops again within 20 seconds of coming back, Siku treats it as the same outage, and if the connection keeps failing it asks the server for another way to play the title after two minutes instead of retrying forever. After 20 seconds of smooth playback, a later dropout gets a full two minutes of reconnecting again.

**Needs testing on a real Roku:** short network cuts during playback (one, two close together, and a connection that keeps failing).

## v0.13.0

From Silo's Android TV app (November 17, 2026).

**Better**
- **See who shared a collection:** collections another profile on your account shared show who made them ("by Sam") under the poster. Your own collections still show how many titles they hold.
- **Every collection fills the big picture at the top of Home** while you're on it: its backdrop, or its poster when it has none.
- **A collection opened from Home opens in its own library,** and on a mixed library's Movies or Series page your personal collections open filtered to that page's titles.
- The "by …" line is translated into all of Siku's languages.

**Fixed**
- **Collections from ebook libraries no longer appear on Home.** A TV has no reader for them.
- **One broken collection from the server no longer hides the others** in its row.

**Needs testing on a real Roku:** rows of collections appearing when your libraries load late, collection posters at the top of Home, and long "by …" names.

## v0.12.0

From Silo's own apps (November 17, 2026).

**New**
- **Rows of collections on Home and in your libraries.** When your server adds a row of collections, it now shows up: one poster per collection with its title and how many titles it holds. Pick one to see what's in it. From Home you see everything in the collection; in a library, just that library's titles.
- **Collections with a backdrop fill the top of the screen** while you're on them, with the collection's name and how many titles it holds.

**Better**
- **An empty collection now says so** ("This collection is empty") and offers a Back button.

**Needs testing on a real Roku:** the collection backdrops at the top of Home, long rows of collections on older models, and personal collections from a real server.

## v0.11.0

From Silo's Android TV app (November 17, 2026).

**New look for audiobooks**
- **Audiobook pages are a full-screen cover page** that shows where you are in the book (a progress ring, the current chapter and how much is left), the series, and who wrote and reads it.
- **New buttons:** Chapters opens the chapter list; Finished marks the book finished or not (if the server refuses, it changes back and tells you why). Start Over appears only when you have progress, and Play says Play Again near the end.
- **An About section** shows the description beside the author, narrator, publisher, release date, length and format; press OK to read the whole description.
- **The audiobook player takes its colours from the cover:** a softly drifting background while the book plays, and the progress bar and chapter name in the cover's colour.

**Better**
- **Book titles no longer repeat the series** the server adds ("Orbit Cycle 2 - A Wider Orbit (2 of 2)" shows as "A Wider Orbit"), while titles like "Dune Messiah" stay whole.

**Needs testing on a real Roku:** the drifting background (smoothness on older models), how the new page looks on a TV, and long languages in the button row.

## v0.10.0

From Silo's Android TV app (November 16, 2026).

**Better**
- **Detail pages open instantly:** movie and series pages opened from a card show the title, details and artwork straight away and fill in the rest as it loads. Play says "Loading…" until it's ready.
- **Long profile names on Who's watching wrap onto a second line,** so names that start the same ("Grandma Jo", "Grandma Bea") are told apart.

**Fixed**
- **WAV audiobooks play:** Siku now tells the server it can play them, so they are no longer refused with "No validated playback route".

**Needs testing on a real Roku:** a WAV audiobook playing with sound, two-line profile names with many profiles, and no blink when a page's full backdrop replaces the card's.

## v0.9.0

From Silo's Android TV app and Silo's own Roku app (November 16, 2026).

**New**
- **Twelve more languages:** Siku now speaks Dutch, Italian, Polish, Turkish, Swedish, Danish, Norwegian, Finnish, Czech, Croatian, Russian and Ukrainian. Pick one in Settings › General › App language, or set your Roku to it.

**Better**
- **Counts read naturally in every language,** for example "3 сезона" but "5 сезонов", and large numbers use your language's thousands separator. In French and Brazilian Portuguese an empty count now shows 0 instead of 1.
- **During AI translation, subtitle lines that overlap stack neatly,** so a line that stays on screen no longer jumps up and down.

**Fixed**
- After you stop watching, the title's page shows the right resume point and watched marks even when your server was slow to take the stop.

**Needs testing on a real Roku:** Russian and Ukrainian letters at 1080p, whether long words (Finnish, Polish, Russian, Ukrainian, Croatian) fit on buttons and in the player, and memory on low-memory models with the larger fonts.

## v0.8.0

From Silo's Android TV app and Silo's own Roku app (November 15, 2026).

**Better**
- **The seek bar marks every intro, recap, credits and preview section,** each in its own colour (blue, orange, purple, cyan), and the marks stay visible after you pass them.
- **Specials come first** in a series' season list, before Season 1. A show you haven't started still opens on a regular season, and a special's page offers "Go to Specials".

**Fixed**
- **Seeking from a Skip button:** with the player controls showing, Left and Right now skip back and forward while a Skip Intro, Recap or Credits button is selected, and holding them starts fast seeking.

**Needs testing on a real Roku:** holding Left or Right on a Skip button, and how the coloured marks look over the bar.

## v0.7.0

Asked for by a user (November 15, 2026), matching Silo's Android TV app.

**Better**
- **Episode cards on a series page follow your Poster Size setting:** smaller on Compact, bigger on Large, with their badges, watched check and progress bar in step. The rows below move to make room.

**Fixed**
- The "Translated by AI" mark on an episode card now sits on the date line instead of touching the description.

**Needs testing on a real Roku:** the Large episode cards when focused (the lifted picture and its shadow must not be cut off at the top), and text wrapping on Compact cards.

## v0.6.0

From Silo's Android TV app and Silo's own Roku app (November 14, 2026).

**Better**
- **Library sorting like Silo's website.** The sort menu now offers the same options, names and starting directions. TV libraries add "Latest Episode Added" and "Latest Episode Air Date"; "Rating" is now "IMDb Rating" next to "TMDB Rating", and "Runtime" is now "Duration". Content Rating, Bitrate, Progress, Date Viewed and Plays are new, and the Rotten Tomatoes sorts appear when your server shows those ratings. Favorites, Watchlist and collections leave out the sorts that depend on your own watching.
- **The sort menu opens on the current sort and scrolls,** and a sort you saved stays selected.
- **Large counts are easier to read:** "1,284 titles" ("1.284 Titel", "1 284 titres") on library and collection pages, collection cards and person pages.
- **No "Explore all" on a Continue Watching or Next Up row that already shows everything.**
- **More translated text,** from Silo's latest translations.

**Fixed**
- **A video that stops early picks up again.** If the server or network stops sending before the end, Siku continues where it stopped instead of treating the episode as finished. If it stops at the same point again, nothing plays next by itself and the episode is not counted as finished.

**Needs testing on a real Roku:** the early-stop pick-up, the sort menu layout with long names, and French counts.

## v0.5.0

From Silo's Android TV app (November 14, 2026).

**Better**
- **Badges on Continue Watching cards and episode thumbnails follow Poster Size.** They now grow and shrink with the Poster Size setting (Settings › General), like badges on posters already did.
- **An episode's watched check grows with Poster Size too,** so it matches the badges.

**Needs testing on a real Roku:** how readable and crowded Large badges are on wide cards, Compact badges on small cards, and that changing Poster Size redraws the cards smoothly.

## v0.4.0

From Silo's Android TV app and Silo's own Roku app (November 13, 2026).

**New**
- **Edition button.** Titles with several editions (such as Theatrical and Director's Cut) now have an Edition button on their page. Pick the cut you want; Version's Auto then chooses the best file of that cut for your quality setting and never switches to another cut.
- **The page opens on the edition you watched last,** and Play always starts the file the page shows.

**Better**
- **Watch-progress bars stay visible on bright artwork.** Bars on posters, episode cards and Continue Watching are now an outlined dark bar with a bright fill, and card badges sit clear of them.
- The Version button shows a stack of videos instead of a camera.

**Needs testing on a real Roku:** the new progress bars at TV distance, the Edition and Version icons, German and French Edition labels, and playing a picked edition on a server whose files carry editions.

## v0.3.0

Fixes from two full reviews of Siku (November 12, 2026): our own, and one another project did of an older version, checked against today's Siku. Also profile management from Silo's Android TV app.

**New**
- **Manage profiles from "Who's watching?".** Choose Manage (with the primary profile's PIN if it has one) to rename a profile, set, change or remove its PIN, turn Kids on or off, delete it (never the primary profile) or add a new one, like Silo's Android TV app.
- **Audiobook skip interval.** In the audiobook player, pick how far the skip buttons jump (it applies to every device on your profile on servers that support it).
- **Voice typing** in Search and in the server address and user name fields (never in password fields).
- **Hold Up or Down to keep moving** in the A–Z bar, side panels, the "more" menu and the subtitle dialog.

**Fixed**
- **Phone handoff:** "Add server" while a phone has handed off a profile no longer signs the TV out and deletes its account.
- **Safety:** a malformed message from another device on your network can no longer close Siku.
- **Playback:**
  - Changing quality, audio or subtitles while another change is still on its way no longer mixes them up ("Couldn't change the audio track").
  - Quick skips during a seek on 4K/HEVC streams add up and reload once.
  - A resumed title no longer restarts at 0:00, and a slow start no longer resets your Continue Watching place.
  - Up Next counts down the time actually left instead of cutting off the credits, and pressing Up Next yourself shows the card without a countdown.
  - "Try again" continues where playback stopped, with the same audio and subtitles.
  - The sign-in is renewed for the whole length of a film; if the server refuses the video once, Siku renews and reconnects.
  - Pressing Back while a video is starting no longer leaves a session running on the server.
  - Player menus scroll past 8 rows ("9–16 of 24"), and Chapters opens on the current chapter.
  - The Auto-play toggle in the player now sticks, and an error closes open menus instead of appearing behind them.
  - Auto-skipped credits say "Credits skipped".
  - Live AI subtitles reconnect when the connection drops mid-job, keeping the lines already shown.
- **Audiobooks and music:**
  - Your place in a book is kept in its first 5% and last 10%, where the server doesn't save it.
  - Pausing for over 30 minutes no longer loses the session, and a stream error retries once.
  - Sleep timer: "End of chapter" follows seeks, the timer only counts while something plays, and "End of track" really stops.
  - A part that reports finished too early restarts instead of being skipped. Back waits for your place to be saved.
  - Music: an artist's first track starts at 0:00, and picking a track plays the right one.
- **Sign-in and accounts:**
  - Signing out (or forgetting an old account) ends its session on the server, even when its sign-in had expired.
  - Renewed sign-ins are no longer lost while you switch accounts or a phone has a profile.
  - Change Account during a phone handoff hands the phone's profile back first.
  - Network errors say what happened (a timeout, an answer too large) instead of always "check your connection", and a page that fails because the connection dropped is tried once more.
- **Browsing:**
  - Library and Home pages are freed when you leave them (memory no longer grows with every tab switch).
  - On a slow server, switching seasons quickly no longer shows another season's episodes.
  - Search loads more than 40 titles as you scroll, says "1 result", and "All" no longer shows ebooks or comics. Filmographies load more than 60 titles and show a count.
  - Row titles in For You and Requests, badge text and the saved Home screen follow your language.
  - Favorites, Watchlist and History refresh when something changes; Back from them returns Home.
  - Retry buttons get focus, and the Movies and Series tabs come back by themselves if they failed to load at start.
  - Home's background picture follows focus back to the previous card, and the marquee follows the card that slides in after a removal.
- **Settings:** your subtitle style is sent the way the server expects; Force HDR and Force Dolby show their new value at once; Home Sections are saved per server and profile; the profile picker scrolls with 13 or more profiles.
- **Deep links** from outside the app play only movies, episodes and videos.

**Needs testing on a real Roku:** the Up Next countdown, resuming, Try again, long films past an hour, quick skips during a 4K seek, live AI subtitles past an hour, audiobook resume near a book's ends, long pauses and the sleep timer, hold-to-scroll, profile renames on the Roku keyboard, voice typing, and memory staying flat across tab switches.

## v0.2.0

One change from Silo's Android TV app (November 12, 2026). Siku's version now goes up by 0.1 with every release.

**Better**
- **"Still watching?" waits for a real break.** With the Still Watching prompt turned on (Settings › Playback › Episodes), Siku counted only the episodes you started with Play Now as you still being there. Now pausing, skipping back or forward, scrubbing, jumping to a chapter, pressing Skip Intro or Skip Credits, and voice or phone-remote pause and seek commands count too, so the prompt comes only after episodes that really played on their own. Automatic intro skipping doesn't count.

**Needs testing on a real Roku:** a binge with the prompt set to a small number of episodes, pausing in between.

## v0.1.47

Two changes asked for by a user (November 12, 2026).

**Better**
- **AI subtitles from audio say what they are doing.** While Siku makes subtitles from the audio, the progress line now reads "Transcribing…", or "Transcribing and translating…" only when they are also being translated, instead of "Translating…" for everything.
- **Untagged audio is transcribed only.** When the audio track has no language tag, Siku now asks the server just to transcribe it (the server works out the language) instead of transcribing and translating, which slowed every part of the job. If the audio turns out to be in a different language from the one you picked, the subtitles stay in the spoken language.

**Good to know:** how soon the first lines appear while transcribing depends on the server's `subtitle_ai.live_asr_chunk_seconds` setting; left unset, the server transcribes 10 minutes of audio before the first lines can show.

## v0.1.46

Four changes from Silo's Android TV app (November 11, 2026).

**New**
- **Shared Rokus start at Change Account.** When Siku asks who's watching at each start (Profile Selection set to Every time, or a timed choice that ran out) and more than one account is saved on this Roku, it now opens Change Account instead of the last account's profiles, so the next person doesn't land in someone else's account. Choosing an account opens its only profile, or its profile picker. With one saved account, or Profile Selection set to Automatic, nothing changes.
- **Add Profile.** The profile menu now shows Switch Profile only when the account has more than one profile. With a single profile it offers Add Profile instead (unless the server allows just one), which asks the main profile's PIN if it has one and then lets you name the new profile, give it a PIN and mark it as a child profile. Change Account now sits right under it.

**Better**
- **Watched marks like Silo's.** A poster's top-right corner shows a small green check on a watched title, or how many episodes are left on a show you've started, whether or not badges are on. Badges along the bottom wrap onto a second row when both corners are full and stay clear of the progress bar, and badge text uses each style's letter spacing. Wide Continue Watching cards no longer show the check.
- **Profile menu.** The line under your name names the server first, Sign Out is shown in red, and the extra divider under the header is gone.

**Needs testing on a real Roku:** creating a profile from the new form (the simulator can't type on the Roku keyboard), the new check and episode count at TV distance, the red Sign Out and the new Add Profile icon, and starting at Change Account with a content link.

## v0.1.45

Siku in more languages (November 10, 2026).

**New**
- **Siku speaks Spanish, German, French and Brazilian Portuguese.** Menus, buttons, settings, the player and messages now follow your Roku's language (Settings › System › Language on the Roku). Most of the wording comes from Silo's own apps, so the words match what you see on your phone; the rest was translated for Siku. Home row titles and the server's error messages are translated too when the server names them. Any other Roku language keeps English.
- **App language setting.** Settings › General › Language lets a profile pick its own language for Siku ("Match device" is the default). The choice is saved on the server with the profile, so it follows the profile to your other TVs. This row appears on Silo servers that support the setting. Audio, subtitle and description languages are separate settings, as before.

**Needs testing on a real Roku:** the longer German and French words on buttons and narrow labels (Up Next, error buttons, the calendar, the Kids badge) were checked in the simulator only.

## v0.1.44

A fix asked for by a user (November 8, 2026).

**Fixed**
- **Running times show up again on servers that don't store them.** A movie or episode page now shows how long the video is even when the server has no running time on record for it: Siku uses the length the server measured from the file, like Silo's own apps. Before, those pages showed no running time at all.

## v0.1.43

One change past Silo's Android TV app, asked for by a user (November 7, 2026).

**Better**
- **AI subtitles show up within seconds.** When you pick Translate with AI in the player, Siku now shows the translated lines as the server makes them, starting where you are in the video, the way Silo's website does. Before, Siku waited until the server had translated the whole file, which can take several minutes. While the lines stream in they are drawn by Siku at the bottom of the picture; when the translation is finished and saved, Siku switches to the saved subtitle track on its own. Picking another subtitle (or Off) stops the live lines. If the translation fails, the subtitle you had before comes back. This needs Roku OS 16 or later and a Silo server that offers live subtitle lines; other Rokus and servers translate as before.

**Needs testing on a real Roku:** live lines on a Roku with Roku OS 16 (the timing against the picture, the look at 1080p, and that the saved track takes over cleanly), and that a Roku on an older OS still translates as before.

## v0.1.42

Two changes from Silo's Android TV app (November 6, 2026).

**New**
- **Remove a failed request.** On the Requests page, a request of yours that failed without delivering anything can now be removed: press * on it, choose "Remove request" and confirm. The confirmation names the title, and "Keep request" is selected first so nothing is removed by accident. Once it is gone, Siku says "Request removed" and the title can be requested again, from the Requests page, Search or the title's page. A request that delivered one quality before another failed keeps no Remove, because it is the record of that copy. If the request was retried or completed since the page loaded, nothing is removed and Siku tells you why. This appears only on servers that support it.

**Better**
- **Episode descriptions say when they are being translated.** When your profile translates descriptions automatically, a show's page asks the server to translate the season you are looking at, and each episode whose description is on its way shows "Translating description…". When the translation arrives, it replaces the text and the episode shows the "Translated by AI" mark. The note is just text, so it adds no stop when you move around with the remote.

**Needs testing on a real Roku:** the Remove confirmation (which button has focus first) and the "Translating description…" line on episode cards at 1080p.

## v0.1.41

Two changes from Silo's apps (November 6, 2026).

**New**
- **Badges on posters, wide cards and episode pictures.** Siku now shows the badges your profile picked in Silo's web app, in the style you chose there: 4K, Dolby Vision, Atmos, the release type, ratings and more. A show or season you've started shows how many episodes are left on its poster. Turn them on or off in Silo's web app.

**Better**
- **Audiobooks keep playing after the server drops the session.** If the server has forgotten your audiobook's playback session (after a long pause or a server restart), Siku starts a fresh one where you were instead of going quiet. If you were paused, pressing Play starts it again. If a server administrator stopped your audiobook or music, the player stops and says so, and doesn't start again on its own. When playback stops on an error, pressing Play tries again from where it stopped.

**Needs testing on a real Roku:** how smoothly Home and library pages scroll with badges on, how the badges look at 1080p, and audiobooks picking up after a long pause.

## v0.1.40

Two changes from Silo's apps (November 5, 2026).

**New**
- **Sign in several accounts from your phone at once.** On the "Enter your server address" screen, Silo's phone app can now sign Siku in to more than one account in one go, on the same server or on different servers, up to six. Each one is saved as its own account. If one of them doesn't work, the others still sign in. When more than one signed in, Siku opens the first account's "Who's watching?" with "Change account" on top, so you can pick which account to use. On HTTPS servers that support it, your phone may only ask you to compare the code for the first account.

**Better**
- **No more flash of text before a show's logo on Home.** The big banner on Home used to show the title as text for a moment before the show's logo appeared. It now waits briefly for the logo; the text only appears if the logo fails to load or takes longer than 0.7 seconds.

**Needs testing on a real Roku:** signing in several accounts with Silo's phone app (and the phone skipping the code check on an HTTPS server), and the Home banner title with slow and fast logos.

## v0.1.39

Four changes from Silo's Android TV app (November 4, 2026).

**New**
- **More than one account on the same server.** "Change account" (on Who's watching, in the profile menu and in Settings › Server) lists your servers and each server's accounts, and lets you add another account on the same server. Your current sign-in carries over automatically the first time you open this version.
- **Sign Out signs out of the account you are using only.** The server and its other accounts stay. Removing the server is offered only with its last account.
- **Expired sign-ins stay on the list.** When an account's session expires, it is marked "Sign in again" and your username is already filled in.

**Better**
- **The show's page moves on after an episode.** When you finish an episode and leave the player, the show's page now lands on the next episode, switching season if needed. If you stopped partway, or were watching on shuffle, it stays on the episode you were watching.
- **Continue Watching keeps your place.** When a show moves on to its next episode, the highlight stays on that show instead of landing on a different title, and a card's options menu left open closes if its card changes.

**Needs testing on a real Roku:** your existing sign-in carrying over, adding and switching accounts, finishing an episode and then going back to the show's page, and the Continue Watching highlight after watching an episode.

## v0.1.38

Two changes from Silo's Android TV app (November 4, 2026).

**New**
- **Digital and physical releases in the Calendar.** Newer Silo servers list movies in the Calendar on the day they come out for home viewing. Those posters now carry a DIGITAL or PHYSICAL tag, so you can tell a streaming or download release from a disc release at a glance.
- **Clear the search in one press.** While the search box holds text, an X button sits to its right. Press Right from the search box to reach it and OK to empty the search: the results go away and the keyboard opens at once, ready for a new search. With the screen reader on it says "Clear search, button", and the search box now says "Search, text field".

## v0.1.37

One change from Silo's Android TV app (November 3, 2026).

**Fixed**
- **Libraries with box sets keep loading.** Silo servers are dropping the option that showed a movie collection (such as all the Harry Potter films) as one box set card in a library grid, and newer servers refuse it, which would have left those libraries empty. Siku now lists a collection's movies as separate titles in the library grid, like Silo's own apps. Box sets are still there in Search and in the box set row on a movie's page.

## v0.1.36

One change from Silo's Android TV app (November 2, 2026).

**Better**
- **Temporary passwords.** If your server's admin gave your account a temporary password, signing in no longer stops at "Failed to load profiles". Siku now says your password needs to be reset and that you can set a new one in the Silo mobile app or on the website, with Sign out selected. Once you have changed it, choose Retry (or sign in again). Other screens that run into this say the same thing instead of a technical message. Siku does not change passwords itself, just like Silo's TV apps.

## v0.1.35

One change from Silo's Android TV app and Silo's own Roku app (November 2, 2026).

**Changed**
- **A shorter profile menu.** Watchlist and Favorites are no longer in the profile menu; they are under For You, as in Silo's other TV apps. The profile menu now reads Switch Profile, History, Requests, Notifications, then Settings, Connect a Phone, Switch Server and Sign Out.

## v0.1.34

One change from Silo's Android TV app and Silo's own Roku app (November 2, 2026).

**Changed**
- **Requests moved to the profile menu.** The top bar is now Search, Home, your libraries, For You and Calendar, as in Silo's other TV apps. Requests is in the profile menu after History (when your server has requests turned on), and Up from the Requests page goes to the profile picture. If your server turns requests off, an open Requests page goes back to Home.

## v0.1.33

Changes from Silo's Android TV app and Silo's own Roku app (November 1, 2026).

**New**
- **Movie box sets.** In a library with box sets turned on (on your server), Browse shows each film collection as one box set card with its film count and how many you have watched. A box set opens to its films in release order, with a Play button for the next film you haven't watched. Search lists matching box sets first, and a movie in a box set shows the set's other films on its page. Servers without box sets look the same as before.
- **A new focus look.** A focused card lifts slightly with a thin white outline and a soft shadow, the same on every kind of card. On a series page the episode Play will start stays outlined while you are on the buttons. Focused buttons, sign-in fields and PIN keys draw their text crisply.

**Better**
- **Subtitles from the video itself.** On servers that support it, subtitles embedded in a video come straight from the stream: they show at once instead of waiting for the server to prepare a file, and switching between them or turning them off no longer restarts playback.
- **Subtitles the server can't show** are listed as "Unsupported format" and can't be picked, so a title no longer fails to start because of one, and automatic subtitles skip them.
- **Seeking far in a 4K or HDR video the server repackages** now lands where you asked instead of several seconds later (on very large streams it may land a few seconds early rather than late), and a resume that opens late moves back to where you left off.

**Needs testing on a real Roku:** subtitles from the stream (switching, turning off), the new card look (nothing cut off at row edges), box sets against a real server, and seek accuracy on 4K copies.

## v0.1.32

One change from Silo's Android TV app (November 1, 2026).

**Fixed**
- **Search no longer lists a title twice.** A title already in your library shows only in the search results, not again under "Available to request". When every match is already in your library, the request row doesn't appear at all.

## v0.1.31

A big update: ideas and device findings from Silo's own Roku app, plus seven changes from Silo's Android TV app (October 31, 2026).

**Signing in and servers**
- Sign-in now starts by asking how you want to sign in: with your phone (scan a code or approve it in the Silo app) or with your username and password. You can switch on the next screen.
- Siku remembers your sign-in for every server you add. Switch Server / Manage Servers lists them (the current one is marked) and switches without signing in again; press * on a server to remove it.
- Sign Out now asks whether to keep the server or remove it too; removing it switches to your next saved server, or back to setup.
- The server address screen has Advanced options: choose HTTPS or HTTP and a port. Error messages are clearer and show the server's own message when it gives one.
- Clearer sign-in messages: "Incorrect username or password." and "Sign-in was declined." with how to try again; the buttons under a declined code no longer get cut off.
- "Open <profile> automatically?" is now a short question with Ask Every Time and Remember.

**Phones**
- Require Pairing is now optional and off unless you turn it on (Connect a Phone, or Settings › General › Phones). Any phone signed in to your server on the same network can control Siku.
- Setting up or signing in with your phone uses Silo's new wording ("Allow this setup?", "Don't Allow", a note to only allow setups you started, and the code to compare with your phone); "You're all set" has a Continue button.
- A phone that goes quiet during setup is let go after three minutes, so another phone can start; it is never dropped while a sign-in is under way.
- Leaving Siku with Back tells phones right away and takes the Roku off their lists; if the Roku is switched off, phones drop it within two minutes rather than over an hour.

**Watching**
- A short Wi-Fi or network drop no longer ends playback or lowers the quality: Siku reconnects and picks up where it was, for up to two minutes.
- After a playback error the player no longer closes by itself or jumps to Up Next.
- Your place is kept more reliably: progress is saved while paused too, a playback the server forgot is picked up again, and the final position is sent again if the server couldn't be reached when you stopped.
- Up Next waits for the last credits on episodes with two sets of credits, so you don't miss a mid-credits scene.
- Subtitles switch more reliably (the language you pick is the one that shows, also on MKV files), no longer cover the progress bar while the controls are open, and an embedded subtitle the server hasn't prepared yet shows "Loading subtitles…" and appears once ready.
- On Rokus that can't play 5.1 AAC, servers that support it now pick a Dolby Digital 5.1 track instead of converting to stereo.
- Links from Roku search and the Roku home screen start the movie or episode straight away (a show or season plays its next episode), also before you've picked a profile.
- Your account sign-in is no longer sent to other servers that stream for your Silo server.

**Browsing**
- Release dates, air dates and birthdays show again (they were blank on recent Roku software).
- Calendar: episodes land on the right day outside the US, and each card shows its air time and every label.
- Watchlist and Favorites on a title's page confirm only once the server has saved them; if it can't, the button goes back and you see why.
- On a series page, More marks the season as watched or unwatched, and * on an episode marks that episode.
- Posters no longer turn grey on a screen left open for a long time.
- Requests shows every Discover row your server's admin set up, in their order, and "Notify me when available" on titles someone else requested.
- Library filters: Decade, Content Rating, Resolution, HDR / Dolby Vision, Studio, Network, Country and languages, several values at once, with "Match all" or "Match any". Saved filters carry over.

**Reliability**
- If Siku closed unexpectedly last time, Home says so once. New Settings › Diagnostics shows how Siku last closed and Siku's own log (kept on your Roku, with addresses, names and sign-in details left out).
- Large libraries and long browsing sessions use far less memory, especially on 512 MB Rokus.
- Developer test links no longer do anything in release builds.

**Needs testing on a real Roku:** almost everything above. Most of all: reconnecting after a Wi-Fi drop, subtitle switching, "Loading subtitles…", deep links from Roku search, sign-out and saved servers, phone sign-in with pairing off, dates and calendar days, and the crash notice. The debug log `telnet <roku-ip> 8085` has new `[siku-servers]`, `[siku-deeplink]`, `[siku-diag]`, `[siku-art]` and `[siku-calendar]` lines.

## v0.1.30

One change from Silo's Android TV app (October 30, 2026).

**Changed**
- **Back from "More Like This" takes two presses, not twenty.** Following one title after another from a page's Related Movies or Recommended Series row no longer piles up pages: Back returns to the title you started from, then to wherever you opened it. Picking that first title again from the row takes you back to it, and pressing OK twice on a card opens it only once. It also keeps fewer pages in the Roku's memory.

**Needs testing on a real Roku:** a long More Like This chain followed by Back.

## v0.1.29

One subtitle fix from Silo's Android TV app (October 30, 2026).

**Fixed**
- **AI subtitles start much sooner.** "Translate with AI" now tells the server which video you are watching, so it works from where you are in short pieces and the progress moves within seconds. Before, it prepared the whole file first and sat at "0% · Preparing audio" for minutes. If the server has lost track of your video, Siku asks once more the old way, so the subtitles still arrive.

**Needs testing on a real Roku:** a "Translate with AI" or transcribe job against a real Silo server, to see the progress start moving within seconds. The debug log `telnet <roku-ip> 8085` prints `[siku-playback] ai subtitle session not found (404); sending again without it` when the fallback is used.

## v0.1.28

Two phone-control fixes from Silo's Android TV app (October 28, 2026).

**Fixed**
- **Phone hand-off stays on your home network.** When your phone reaches your server at its internet address and hands a title to a Roku on your home network, the Roku now connects to the server at its own home-network address (or another address the phone offers) instead of failing or streaming over the internet. It checks each address is really the same server first.
- **Phones find Rokus signed in with an older Siku.** A Roku first signed in with an older Siku now shows up in the phone app's remote list even when the phone reaches your server at a different address.

**Needs testing on a real Roku and phone:** a phone on your server's internet address (or Tailscale) handing a title to a Roku on your home network, and an iPhone on another address finding the Roku. The debug log `telnet <roku-ip> 8085` shows `[siku-cast] handoff address own|phone|endpoint`.

## v0.1.27

Brings Siku up to date with Silo's Android TV app as of October 28, 2026.

**New**
- **Explore all.** Rows on Home and on library pages show up to 20 titles and end with an **Explore all** card that opens the whole row as its own page. A Movies or Series view of a mixed library keeps that filter there. On newer Silo servers, Home and library pages ask only for the titles a row shows, so they load less; older servers work as before.
- **Show artwork for episodes.** On servers that send it, episodes fill the Home banner, the episode page and the Up Next screen with their show's artwork, even when spoiler protection hides episode pictures. Episode posters in grids show the season or show poster instead of a stretched episode picture.

**Fixed**
- **Mark as Watched tells the truth.** If marking a card watched or unwatched fails, the card goes back to how it was and a message says why, instead of claiming it worked.

**Needs testing on a real Roku:** the Explore all card's look and the screen reader reading it, show artwork from a real server (and on the Up Next screen), and that a long "Couldn't mark as watched" message wraps instead of being cut off.

## v0.1.26

Fixes from a full review of Siku, plus a library fix from Silo's Android TV app (October 27, 2026).

**Fixed**
- **Titles and playback on a Roku.** A line added in v0.1.23 is refused by Roku's own compiler, which could stop title pages and the player from opening on a real Roku. If v0.1.23–v0.1.25 couldn't open titles for you, this is the fix. Releases now check for this automatically.
- **Library filters work again.** Unwatched, Watched, In Progress, Favorited and Watchlist showed "Something went wrong" with current servers.
- **No more frozen player.** Opening a title from the Roku home screen, search or the mobile app while something plays no longer leaves a dead player behind when you press Back.
- **You stay signed in.** A temporary server or network problem no longer signs you out; Siku only asks you to sign in again when your session has really expired.
- **Next episode.** Starting the next episode quickly can no longer be disturbed by the previous episode's late answers, and its subtitles no longer carry over. A show's page moves "Play" to the right episode after you watch one or mark it watched.
- **Phone control.** Signing out or changing server while a phone's profile is playing now sticks (your old account no longer comes back), signing out disconnects every phone, and phones see the TV as ready as soon as they connect.
- **Smaller fixes:**
  - Up Next waits until an open menu is closed.
  - A paused stream stays paused after a far jump.
  - The connection speed test works on PIN-protected profiles.
  - "Change server" on the sign-in screen cancels the pending sign-in code.
  - A setting you just changed no longer flips back.
  - If a show's episodes fail to load, there's a Retry button you can reach with the remote, and a failed "load more" no longer pops up an error on every button press.
  - Home opens instantly more often (large Homes and non-English titles are now saved), and switching profiles no longer leaves the previous profile's Home behind.
  - A seventh phone is told "too many devices" (when pairing is off), the TV keeps announcing itself after its network address changes, and Siku ignores oversized or repeated network messages.
  - Connect a Phone now says plainly that, without pairing, any device on your network that names your server can connect.

**Needs testing on a real Roku:** that titles and the player open (the compile fix), staying signed in through a server restart (`[siku-auth]` lines in `telnet <roku-ip> 8085`), Up Next and subtitles between episodes, and signing out while a phone's title plays.

## v0.1.25

Brings Siku up to date with Silo's Android TV app as of October 27, 2026, with two more ideas from [ManavA/silo-roku](https://github.com/ManavA/silo-roku).

**New**
- **Voice control while watching or listening.** Say "pause", "resume", "stop", "fast forward", "rewind", "replay" or "skip ahead 2 minutes" to your Roku voice remote. Skips move by the same amounts as your remote's skip buttons. While a video is loading or changing quality, Siku turns the request down instead of ignoring it. Works for audiobooks and music too.
- **Home opens instantly.** Siku remembers your Home rows from last time and shows them straight away, then updates them once your server answers, without moving you off the card you were on. Pictures appear with the update. The saved Home is cleared when you sign out or switch server or profile.

**Changed**
- **Every card shows its title.** As in Silo's Android TV app, the "Captions" and "Preset" choices are gone from Settings › General › Cards & Posters; every card shows its title and details, and Poster Size is still yours to choose.
- **The screen reader reads the player's panel.** With Roku's screen reader on, the player's Info, Video, Audio and Subtitles panel and the choices it opens are read out: the option, whether it is selected, and its position.

**Needs testing on a real Roku:** voice commands (the debug log `telnet <roku-ip> 8085` should show `[siku-voice] transport events enabled=true`, then one line per command), whether the saved Home survives restarting the channel (`[siku-home] cache hit` on the second launch), and the player panel's speech.

## v0.1.24

Improvements inspired by another Roku client for Silo, [ManavA/silo-roku](https://github.com/ManavA/silo-roku), adapted to Siku.

**New**
- **Find servers on your network.** The server screen now lists servers found on your home network. Pick one and confirm it; Siku checks the server is the one it claims to be before connecting. You can still type an address while it searches, and it tells you when none were found.
- **Original picture with sound on newer servers.** On servers updated after October 26, 2026, titles the server repackages can keep their original video (including 4K, HEVC and HDR10) instead of being converted to H.264. Jumping far ahead or back in such a title asks the server to restart the stream there. Dolby Vision profile 7 files play as their HDR10 picture. If these titles play without sound or fail on your Roku, turn off **Settings › Playback › Experimental: MPEG-TS Copy**.
- **Screen reader.** With Roku's screen reader on, Siku reads out buttons, tabs, settings, the PIN pad and the profile picker as you move between them. It never reads passwords or PINs.

**Changed**
- **Playback recovers by itself.** When a video fails or keeps stalling, Siku asks your server for another way to play it, and on Auto quality steps down 1080p → 720p → 480p. A quality you picked yourself is kept.
- **Numbered errors.** Playback errors show a number, such as "#3001 … (Roku -5)", so a report can say exactly what failed, and Siku tells your server what went wrong.
- A title that shows no playable file is checked once more before Siku gives up.
- Siku copes better when your Roku runs low on memory: screens you are not looking at let go of their pictures and reload them when you come back. Pictures also load at the size they are shown.
- Phone remote control and phone sign-in are steadier on busy networks: a slow phone can no longer hold up the TV.
- Roku now measures Siku's start-up correctly: it ends when Home is on screen, and time spent signing in or choosing a profile doesn't count.

**Fixed**
- Home's background picture could go black after a picture reloaded.
- Numbers a server sends as text are read correctly.
- Siku ignores oversized or malformed answers from devices on the network, double-checks secure (https) connections, and refuses server addresses crafted to reach anything but the server's current API.
- The device console no longer shows audio stream links.

**Needs testing on a real Roku:** Find servers (the debug log `telnet <roku-ip> 8085` prints `[siku-lan] mdns step` and `discovery complete` lines), whether repackaged titles play with sound (`[siku-playback]` shows `tscopy=true` and `seg=mpegts`), playback recovery (`recovery <n>` lines), the screen reader, and low-memory behaviour.

## v0.1.23

Brings Siku up to date with Silo's Android app as of October 26, 2026.

**New**
- **Control Siku from your phone.** In Silo's app on your phone, tap the cast button and pick this Roku, or scan the code in Siku under **Profile › Connect a Phone**. You can start a title, pause, seek, change audio and subtitles, or mute, and the phone shows what's playing. If the phone uses another profile, Siku plays as that profile and switches back afterwards. Remote Control can be turned off in Connect a Phone; by default only a phone that scanned the code can connect.
- **Sign Siku in from your phone.** While Siku shows its server or sign-in screen, Silo's phone app offers to set up this Roku. Allow it on the TV and confirm the code on the phone.
- **Seek previews.** While you move along the seek bar, a picture of that moment appears above it (when your server has made previews for the video).
- **Fast-scan with a preview.** Hold Left or Right while watching to scan faster and faster with a preview; tap Left/Right to change speed, OK to jump there, Back to cancel. A quick tap still skips as before.

**Changed**
- Audio and subtitle choices you make in the player or on a title's page now apply to the whole series (or the movie) and to your profile's other devices. Choosing Auto on the title page goes back to your profile's defaults.
- Subtitle appearance and the subtitle delay now follow your profile to every device. Turn on **Only on This Device** to keep a separate style and delay on this Roku.
- With subtitles Off and "Show Forced Subtitles" on, forced subtitles for foreign-language dialogue still appear.
- The **Trailer** button has a film-strip icon, so it no longer looks like the Version button.

**Fixed**
- Changing quality no longer leaves you on the old file when the server switches to another version of the title. If that version doesn't have your subtitles, they turn off for now and the next episode picks them again.

**Needs testing on a real Roku:** phone discovery and remote control (the debug log `telnet <roku-ip> 8085` prints `[siku-lan]`, `[siku-cast]` and `[siku-pair]` lines), seek previews (`[siku-trickplay]`), and holding Left/Right to scan.

## v0.1.22

- **New:** a **Trailer** button next to Play on movies and shows that have a trailer. It plays the server's own trailer, or opens the YouTube trailer when there isn't one. Other extras (featurettes, deleted scenes) stay in the Trailers & More row further down the page.

## v0.1.21

Brings Siku up to date with Silo's Android TV app as of October 24, 2026.

**New**
- **Trailers & More** on movie and show pages: the server's own trailers, featurettes and deleted scenes play right away. YouTube trailers open in the YouTube channel; if your Roku can't open it, Siku shows the link and a QR code to watch on your phone.
- **Who's watching?** Siku can ask for a profile when it starts: Settings › General › Profile Selection (Automatic, Every Time, After 1 Hour, After 12 Hours). A new Roku asks every time and offers to remember the first profile you pick.
- **Spoilers** settings (Settings › Playback): hide the pictures and descriptions of episodes you haven't started.
- **Theme music** on movie and show pages, if you turn it on (Settings › General › Theme Music, with Loop). It plays at your TV's volume and stops when a video starts.
- **Up Next** now shows the next episode's picture and an **On Deck** row of other things you're watching.
- **Lower quality when buffering** (Settings › Playback): when a video keeps buffering, Siku can lower the quality by itself, ask first, or never; you can restore it, and Settings shows and resets any speed limit it learned. Settings can also test your connection speed.
- Descriptions translated by AI are marked "Translated by AI".

**Changed**
- Playback settings have **Resolution** and **Maximum Bitrate** instead of one Quality list. "Original" is gone, because Auto already plays the original file whenever it can.
- The player's Quality menu lists Auto first, shows each quality's bitrate, and ticks the quality that's actually playing.
- Libraries you hid in the server's web settings no longer appear in Siku.
- Library browsing remembers your sort and filters for each library and profile ("Preserve sort & filters" in the Filter panel turns it off).
- Approving and declining requests now happens only in the server's web admin; the Requests tab shows your own requests.
- Next Up cards say "Remove from Next Up", and removing one clears that whole show from your rows.
- Episode cards read "S01E02 · Title" with the air date and runtime underneath.
- Titles without artwork show a soft Siku-coloured glow with a film, TV or headphones mark instead of a blank tile.
- Artwork is requested at the size Siku draws it, on servers that support it, so posters and backdrops look sharper.
- The sign-in code is shown in large, easy-to-read digits.
- AI subtitles say whether they are a translation or a transcription. On servers without AI translation, the AI dialog makes subtitles in the spoken language instead of failing.
- Automatically chosen subtitles prefer a track inside the video over an external file, and the subtitle menu says where each track comes from.

**Fixed**
- If an administrator ends what you are watching, Siku stops playback and tells you, instead of carrying on.
- If an administrator changes your access, Siku returns to "Who's watching?" so you can pick your profile again, instead of every screen failing to load.
- An empty library says "This library is empty" instead of "No titles match".
- In a library that mixes movies and series, the Movies and Series views recommend only that type and no longer offer a Shuffle that mixes them.
- Skip Intro and Skip Credits use the markers of the version you are actually watching.

**Needs testing on a real Roku:** the YouTube hand-off, theme music sound, lowering quality when buffering, the speed test, and subtitles inside converted streams. The debug log (`telnet <roku-ip> 8085`) prints `[siku-trailer]`, `[siku-theme]` and `[siku-playback]` lines for each.

## v0.1.20

- **Changed:** the Progressive Remux experiment is marked as failing on the Streaming Stick 4K
  (tested); it stays available, off by default, for anyone testing another Roku model.
- **For troubleshooting:** when the Roku's player reports an error, the error code and message
  are now also written to the debug log as `[siku-playback] video error …`.

## v0.1.19

- **New (experiment):** Settings › Playback › **Experimental: Progressive Remux**. Offers the
  Silo server a second way to keep the original video and convert only the audio: one MP4 stream
  over plain HTTP instead of HLS. Roku may not play it; turn it off if videos stop starting.
- **New (diagnostic):** a hidden stream-test screen. Launch it with
  `curl -d '' "http://<roku-ip>:8060/launch/dev?debugScreen=StreamTestScreen"`. It plays
  Apple's public HLS samples (HEVC and H.264 fragmented MP4 with separate audio, and MPEG-TS),
  the last stream Siku played from your server, or a URL given as `&debugUrl=...`, and reports
  the Roku's player state and the audio tracks it finds (also printed as `[siku-streamtest]`).

## v0.1.18

- **Changed:** when Force Dolby Audio Passthrough makes the server send a Dolby track your TV
  did not ask for, the player says so once, so silence is understood as the TV refusing Dolby
  rather than a Siku fault.

## v0.1.17

- **Fixed:** choosing a non-default audio track on the details page no longer forces the server
  to repackage or convert the file. Siku now tells the server it can switch tracks inside a
  directly played file (Roku can, for MKV and MP4), so the file direct-plays and the chosen track
  is selected on the Roku.
- **For troubleshooting:** the debug line shows the requested audio and subtitle tracks and the
  server's selection (`audio_req=`, `sub_req=`, `sel_audio=`, `sub_mode=`).

## v0.1.16

- **Fixed:** after switching the audio track during playback, the Audio menu kept showing the old
  track name. It now shows the new track (with "Applying…" while the server switches over).
- **Changed:** when the Roku's audio output is set to 5.1 surround, Dolby Digital is treated as
  playable even if the Roku's own check says otherwise. Jellyfin's Roku app does the same because
  some receivers report it wrongly.

## v0.1.15

- **New:** Settings › Playback › **Force Dolby Audio Passthrough**. Some TVs do not tell the Roku
  that they accept Dolby Digital / Digital Plus, so the Roku reports "stereo only" and the server
  converts every Dolby track to AAC. This switch tells the server the Roku can take Dolby, so the
  original track is sent untouched. A Roku app cannot change the HDMI audio output itself: if you
  get no sound with it on, turn it off. The debug line now shows `forcedolby=` and `forcehdr=`.

## v0.1.14

- **Fixed:** silent video. When the Silo server repackages a file as a stream ("remux"), Roku
  plays the picture but not the sound: Roku's HLS player does not accept audio mixed into
  fragmented-MP4 segments, which is how Silo packages remuxes. Siku now tells the server to use
  that route only for H.264 conversions (which Silo packages as MPEG-TS, with sound) and keeps
  HEVC, 4K and Dolby Vision for direct play. If a remux still arrives, Siku asks the server once
  for another route, and says so if none exists. The full fix needs a change in the Silo server;
  the request is written up in `docs/upstream/silo-server-roku-hls-audio.md`.
- **Fixed:** Dolby Vision profile 8 files can now direct-play as HDR10 when the TV or receiver
  does not take Dolby Vision, instead of being repackaged.
- **New:** the Audio menu lists the file's audio tracks from the server when the stream only
  carries one, and switching asks the server for that track. Image-based or styled subtitle
  tracks (PGS, VobSub, ASS) are listed with a note that Roku cannot show them.
- **Fixed:** the Roku's audio and HDR abilities are checked again at every playback start, so
  turning a soundbar or receiver on or off, or changing the Roku's HDMI audio mode, takes effect
  on the next video.
- **Fixed:** an error printed in the debug log while listing the display's properties.

## v0.1.13

- **Fixed:** no sound when the server repackaged a video as a stream (for example a Dolby
  Vision file on a Roku that reports no Dolby Vision, so the server keeps the HDR10 layer). The
  original Dolby Digital audio was copied into that stream and played silent on Roku. Siku now
  asks for AAC on that route, so you get sound. Files that play directly still send Dolby
  Digital and Dolby Digital Plus to your TV or receiver untouched.
- **For troubleshooting:** the `[siku-playback]` debug line also shows your Roku model and
  exactly what it reports about your TV (Dolby Vision, HDR10, HLG...).

## v0.1.12

- **Fixed:** videos no longer drop to 720p. Choosing Original, Auto or 4K in Settings used to
  leave an old 6 Mbps limit in place, so the server shrank everything to 720p. Those choices now
  remove the limit, and "Original" never sends one.
- **Fixed:** the quality no longer shows "at 6 Mbps" when you did not choose a limit.
- **Improved:** Siku now tells the server exactly what your Roku and TV can play: 4K, Dolby
  Vision (with its profiles), HDR10, HDR10+, HLG, HEVC 10-bit, and which surround formats
  (Dolby Digital, Dolby Digital Plus, DTS, TrueHD) your TV or receiver accepts as they are.
  The server can then send the original video and audio instead of converting them.
- **New:** Settings › Playback has the Android TV HDR options: Profile 7 HDR10 Fallback (under
  Dolby Vision) and Force HDR Passthrough. They appear when your TV supports them.
- **Fixed:** the player's info panel shows what is really playing: Direct Play, Remux or
  Transcode, the video format (for example HEVC · 4K · Dolby Vision) and the audio (for example
  E-AC3 5.1), plus the original file's details. The Video tab adds HDR and Dolby Vision switches.
- **New:** the buffering screen shows a percentage, and the progress bar shows how much is
  loaded ahead when the stream reports it.
- **Fixed:** Back now leaves Search from anywhere on the screen, and Up from the search box goes
  to the top bar.
- **Fixed:** long audio, subtitle and version lists scroll inside the screen instead of running
  off the bottom, with arrows when there is more.
- **For troubleshooting:** each video start writes one line to the Roku debug log
  (`telnet <roku-ip> 8085`) starting with `[siku-playback]`, listing what Siku told the server
  and what the server chose.

## v0.1.11

A full review of the app, fixing problems before they show up on your TV.

- **Fixed:** many places that could crash if your server sends a number as text (sign-in
  timers, video length, chapters and intro markers, episode and season numbers, resume
  positions, library counts, notification count, audiobook parts). They now read either form.
- **Fixed:** the highlighted card was also cut off at the top on the Calendar, a person's
  filmography and the Search results grid. It now shows in full, as on Home since v0.1.9.
- **Fixed:** on the Requests page, the Home banner could show through under the request banner.
- **Fixed:** the A to Z letters in libraries now scale to fit the rail.
- **Fixed:** buttons, chips and panels size correctly even when their width works out to a
  fraction of a pixel.
- **Fixed:** profile tiles on the Who's Watching screen can always take the remote's focus.
- **Changed:** long notification texts measure their height reliably, so rows don't overlap.

## v0.1.10

- **Fixed:** subtitles now turn on by themselves according to your Subtitles settings, the same
  way the Android TV app does it:
  - **Always:** the best track in your chosen language starts on every video.
  - **Auto:** subtitles start when the audio is in another language; with Show Forced Subtitles
    on, a forced track (signs and foreign dialogue) starts for audio in your language.
  - **Off:** no subtitles.
  A full track is preferred over forced or SDH ones. A subtitle you pick on the details page,
  or Off chosen there, still wins.
- **Note:** this applies to text subtitles (SRT and WebVTT), which are the kinds Roku can show.

## v0.1.9

- **Fixed:** the highlighted poster was cut off at the top of each row on Home, and in the cast,
  "More like this", search and request rows. The enlarged poster and its outline now show in
  full.

## v0.1.8

- **New:** Settings now matches the Android TV app. The General, Playback, Subtitles and
  Server pages hold the same groups and rows: Home Sections (hide and reorder rows), Cards &
  Posters (preset, poster size, captions, Only This Device), Show title art, Show Audiobooks,
  Metadata Language, Quality (with bandwidth presets), Audio Language, Dolby Vision, Auto-Play
  Next Episode, Show Next Up, Skip Intros, Skip Credits, Rewind on Resume, Still Watching
  Prompt, Skip Back / Skip Forward, Reset Playback Overrides, subtitle Language, Behavior and
  Show Forced Subtitles, the custom subtitle appearance (font, colors, opacity, outline,
  background, position) and the server details.
- **New:** most of these settings are saved on your Silo server for your profile, so a choice
  made on Siku is used by your other Silo apps and the other way round. Siku shows what the
  server resolves and falls back to the values saved on the Roku when the server is unreachable.
- **Changed:** the player follows those settings: streaming quality and bandwidth cap, skip
  intervals, intro and credits skipping, auto-play, when the Up Next card appears, rewinding a
  few seconds when you resume, and pausing auto-play after several episodes in a row. Home
  honours the hidden rows, their order and "hide watched items"; cards follow the poster size
  and caption choice; title art can be turned off.
- **Note:** the subtitle appearance choices are saved for your other devices, but on Roku
  captions keep the style set in your Roku's own Settings › Accessibility › Captions style.

## v0.1.7

- **Fixed:** the empty white circles in the top bar. The tabs now show their names (Home,
  Movies, Series and so on) and the highlight follows the selected tab.
- **Fixed:** the empty buttons in Search now show their labels.
- **Fixed:** the highlight in the subtitle menu now moves with your selection.
- **Fixed:** the same cause was also affecting the player's settings menu, the More menu on
  detail pages, the side panels and action menus, the Calendar day strip and the A to Z rail;
  they now all show the right text and highlight the right row.

## v0.1.6

- **Fixed:** the subtitle menu in the player now names tracks by language ("English") instead
  of showing the file format ("SUBRIP").
- **Changed:** every piece of on-screen text now gets its own font setup. This was an attempt
  to fix the empty white circles in the top bar and the empty buttons in Search. It did not
  fix them; a diagnostic to find the real cause is in progress.

## v0.1.5

- **Fixed:** crashes that would have hit the profile menu and the Shuffle feature on a real
  Roku, caused by two words Roku's language treats as reserved.
- **Fixed:** the app no longer trips over movie or show details the server sends in an
  unexpected form (for example a runtime stored as text instead of a number).
- **Fixed:** the login details sent with each video stream now use the exact format Roku
  documents, so streams start reliably.
- **Changed:** switching servers or signing out now clears cached playback details, so the
  first video on a new server starts without an extra round trip.

## v0.1.4

- **Fixed:** the app hung on the splash screen. Version 0.1.3 measured text with a tool that
  Roku only allows in background tasks, not on screen. Text is now measured in a way Roku
  permits everywhere.

## v0.1.3

- **Fixed:** opening any movie, show or episode froze the app. The code that built the web
  address for the item used a component Roku does not allow on screen.
- **Attempted:** a fix for the white circles in the top bar (the real cause was still unknown).

## v0.1.2

- **Fixed:** the app would not install on a Roku because of a line of code Roku's compiler
  rejects. Twelve similar lines were corrected at the same time.

## v0.1.1

The first build that installs on a Roku. Everything below had only ever run in a simulator.

- **Connect** to a Silo server by typing its address, with HTTPS tried first.
- **Sign in** by scanning a QR code or typing a code on your phone, or with a password.
- **Profiles:** pick who is watching; profiles with a PIN ask for it.
- **Home:** a backdrop that follows the highlighted title, Continue Watching with progress
  bars, and the rows your server provides (Recently Added, Trending, and so on).
- **Browse** your libraries with sort and filters, collections, favorites, watchlist and
  history. Audiobooks also offer Authors, Series and an A to Z rail.
- **Details** for movies, shows (seasons and episodes), episodes and people, with Play,
  Resume, Watchlist, Favorite and a More menu (mark watched, shuffle).
- **Player** with a seek bar, skip back and forward, audio and subtitle menus, Skip Intro,
  Up Next with auto play, and server-side shuffle.
- **Subtitle tools:** search and download subtitles, AI translation, sync to audio and a
  delay adjustment, each shown only when your server supports it.
- **Audiobooks and music:** detail pages and a now-playing screen with chapters and a sleep
  timer. Music depends on the Silo server adding music support.
- **For You, Calendar, Search, Requests, Notifications and Settings.**
