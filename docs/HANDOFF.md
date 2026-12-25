# Handoff: v2 redesign

Context for picking up this work in a new session. Read the latest session below first, then the older notes, [PRD.md](PRD.md) (client view) and [DEV-PRD.md](DEV-PRD.md) (build plan).

## Latest session: 23 December 2026, the client's review (committed on `v2`, pushed and released as test build 4)

### Start here next session

**State:** all eight items of the client's review are done. `v2` is pushed. The newest public build is [v0.2.5-test.8](https://github.com/afjk-x3/bridgeit/releases/tag/v0.2.5-test.8) (version `0.2.5+7`, 25 December), built from `ff8ab96`, which the tag points at. The end-of-level screen asks for the code only while the next level is locked; everything else is as in test build 7. Codes: `BRIDGE2`, `BRIDGE3` and `FINISH3` are all final (owner, 23 December).

**Background music: keep `background.mp3`.** The client needs the instrumental of the FANBOYS song (owner, 23 December), so do not replace it with another tune. The owner had heard lyrics in it. The measurements of 23 December found no singing, so the track has not been changed:
- Demucs (`htdemucs`) on the whole file: no half-second has a vocal part louder than 20 dB below the music.
- `theme_song.mp3` is tagged as made with Suno. Over 0:30 to 1:10, `background.mp3` matches that song's music without the voice (correlation 0.99), with the original voice reduced by 32 dB or more. The sung melody is not played by another instrument there.
- The Level 3 montage music (`montage.ogg`, Kevin MacLeod's "Carefree") has no singing in the 20 seconds checked.
- In the code, `MusicHold` pauses the background music while the Level 1 song is on screen. This was not listened to on a phone.

The likely cause, not confirmed, is that the track is the theme song's own backing, so people who know the song hear the words in their heads. More vocal removal would not help with that. If the owner still hears real words, ask for the time in the track, and whether it is in the file or only in the app.
- Tools, outside the repo: `C:\Users\garaz\bridgeit-audio-tools` (1.6 GB: Python 3.11, Demucs 4.0.1, PyTorch CPU, `ffmpeg.exe`, the model in `models`). Set `TORCH_HOME` to its `models` folder, then from the tools folder run `venv/Scripts/python.exe -m demucs -n htdemucs --two-stems vocals -o out <file>`. `levels.py` prints the measurements. The full track is already separated in `out/htdemucs/background-original`.

**Next steps, in order**
1. Listen on a real phone, using the list below. It needs a person; the emulator proved playback and volume only. The levels are constants: `_musicVolume` and `_loweredVolume` in `lib/audio/background_music.dart`.
2. Send the client the link to test build 8. For the next build, raise the version in `pubspec.yaml`.

**Improvements done after the review (23 December):** Level 1 opens at the MatchIt question once the song has been heard three times, and the intro car waits at the stop reached (owner request); the Level 3 ending signs fit at 320 px with 1.3x text; the "unlocked" message closes when a level opens; Credits has the sound button; the voice stops at the tap (`VoiceStopper` in `lib/audio/voice.dart`); `docs/DEV-PRD.md` and `docs/MEDIA-CREDITS.md` are up to date. The owner did not pick the clip 23 repeat, so it stays.

**Level 3 place lock removed (24 December, client feedback, tried by the owner on the emulator, released in test build 5):** a watched montage no longer ties the student to that place. Map stays beside Next, and the instructions name the place and offer Choose another place and Watch again. Level 3 still reopens at the instructions for the last place watched in full (`level3_resume_v1`, format unchanged). This supersedes the "place held" notes in the older sessions below.

**Confirmed by the owner (23 December):** the nine beach photos show Fort Ilocandia. The lyric timing, our hints and examples, and the redrawn logo are approved. Each photo was taken by the person who uploaded it to the shared Drive folder, on their own device.

**Credits names added (25 December, released in test build 6):** the photos are by Allyza Mae Agustin and Aiza Jhoana Colobong, and the voice is Michelle Tapia. The in-app Credits name them in one line each instead of one row per photo.

**Send my answers removed (25 December, owner, released in test build 7):** the Level 2 button, the PDF report, the welcome line "Your teacher sees these with your answers." and the packages `pdf`, `share_plus` and `path_provider` are gone. Results are still saved on the phone (`results_v1`), but nothing shows or sends them. This supersedes the notes on the report and `appVersion` in the older sessions below.

**Confirmed by the owner (25 December 2026):** they and the client checked the sound on a real phone, Levels 1 and 3, and the permission to share the photos, song and recordings.

**Test progress cleared (25 December 2026, owner):** the first start of 1.0.0 clears everything a test build saved, once (`_clearTestProgress` in `lib/main.dart`). It then writes `released_v1`; never remove or rename that key, or an update would erase students' progress.

**Working tree:** `test/progress/sound_settings_test.dart` may show as modified. It is a line-ending difference only; leave it out of commits.

**Test setup:** use the AVD `BridgeIt_QA_five`. `Medium_Phone_API_36.1` holds the owner's progress; do not install there. 410 tests pass and the analyzer is clean. App tests get a silent `FakePlayer` from `pumpApp` (`test/support/`).

### What was done

Eight changes from the client's review, one main commit each, plus follow-ups.

| Item | Commit | Result |
|---|---|---|
| 1 | `bb8b49d` | The ended song's button and message say Replay |
| 2 | `7ca60c5` | Only Level 2's done panel has "Send my answers" |
| 3 | `3349f35` | The car crosses in 2.5 s and `BridgeSound` plays a cheer. |
| 4 | `e7dce49` | Quick Facts show `; however,` and `because`, with a note for joining words |
| 5 | `32f8b0f` | Level 3 is written on paper; `level3.completionCode` (`FINISH3`, kept by the owner) finishes it. The travelogue editor and analyzer are deleted |
| 6 | `c640fe2` | `BackgroundMusic` loops at 30%; `MusicHold` pauses it for the song and the montage. Every screen has the sound button (Credits since the later improvements), Level 2 included |
| 7 | `d35d0d1` | `Voice` and `VoiceClips` play the guide's lines; the music drops to 10% meanwhile |
| 8 | `6f6ea4e` | The launcher icon is `logo.svg` without the wordmark. A later commit adds an adaptive icon with the same artwork for Android 8 and later; Android 7 keeps the square PNGs |
| Review | `83a306d` | just_audio's cache is cleared at each start. It keeps an empty copy of a missing sound and never refreshes a replaced one |
| Review | `79ffb33` | A stronger double-submit test for the teacher's code |

**The client's audio files (all present, committed)**
- `assets/audio/background.mp3`: the instrumental of the FANBOYS song.
- `assets/audio/voice/01.mp3` to `26.mp3`: the guide's lines, numbered as in [VOICE-SCRIPT.md](VOICE-SCRIPT.md).

**The bridge sound:** `assets/audio/bridge_crossed.mp3` is "Level Up 03" by rhodesmas (https://freesound.org/s/320657/, CC BY 4.0), chosen by the owner. It is Freesound's 128 kbps MP3 preview, unedited, not the original WAV. No audio file is missing.

**Checks:** analyzer clean, 402 tests pass, release APK builds. On the emulator `BridgeIt_QA_five`, all three levels were completed with the audio and with every audio file missing. Updating from the missing-audio build brought the sound back without clearing data. The bridge sound started once, on arrival, at each of the seven bridges, and ran its full length after the next bridge loaded.

**Still needs a listening check on a real phone** (the emulator only showed which players ran and at what volume)
- Each clip says the words of its bubble in VOICE-SCRIPT.md, and plays on the right screen. The gaps between clips sound natural.
- The balance of the voice (100%), music (30%, and 10% under the voice), theme song and montage music.
- The seam where the background music loops, and how soon it starts after launch.
- The bridge sound: whether it sounds right and is not too loud beside the music (it plays at 100%).
- A phone call, and unplugging headphones, during music and voice.

**Behavior to know**
- Teachers get Level 3 answers on paper, and give the code only after correcting the paper (owner, 23 December). The app only saves the place and time, which reach the PDF report if the student finishes Level 2 again.
- A draft typed in an older version stays saved but is not shown. The right code clears it.
- The voice stops at the tap that leaves a page.
- Opening the app takes audio focus, even when muted, so another app's music will probably stop.
- Clip 23 plays again when the student goes back from the code screen.

## 20 December 2026 — Level 3 cut to five destinations (committed as `875e57c`)

Level 3 now has five places in north-to-south map order: Saud Beach (`saud`), Bangui Windmills (`bangui`), Laoag Sinking Bell Tower (`bell_tower`), Fort Ilocandia (`fort_ilocandia`) and San Agustin Church of Paoay (`paoay`). `la_paz`, `burgos`, `badoc` and `pangil` are removed, with their photo folders and icons. The photos are the client's, resized to 1080 px JPEG with no EXIF. Paoay has three photo files and cycles `1, 2, 3, 1, 2` in `levels.json`, so its montage still lasts 20 s. This supersedes the seven-destination parts of [the final client asset handoff](HANDOFF-FINAL-CLIENT-ASSETS.md).

- **Saved draft:** a `level3_resume_v1` place that no longer exists drops the montage hold but keeps the draft, which pre-fills the editor for the next place (`level3_screen.dart`, `_hold`). No other save key changed.
- **Credits are pending.** Both credits files say "supplied by the client" with the photographer and distribution permission still to confirm. Bangui's six `att.*`/hash-named files and Paoay's third photo have no camera data.
- **Open decisions:** the client must confirm that the nine Fort Ilocandia beach photos show Fort Ilocandia (no landmark is visible; phone GPS only). The bell tower is Laoag's, not Bacarra's (the sign in the photo and GPS agree). Portrait photos sit under the caption panel by about 6–11% at full zoom; `montage_player.dart` is unchanged.
- **Checks:** analyzer clean, 351 tests pass, release APK built and checked offline on an isolated AVD (`BridgeIt_QA_five`) for all 25 slots. Emulator audio was off, so the montage music was not heard.
- **Finished-place check (21 December):** the Level 3 map shows a green check on each place the student has submitted a travelogue for. New save key `level3_done_v1` (a list of place ids, written on submit). An install that finished Level 3 before this change has no list, so the place named in its first result (`results_v1`) is checked too. The key is not cleared on replay.

## 3 December 2026 — final client photo handoff

Start with [the final client asset handoff](HANDOFF-FINAL-CLIENT-ASSETS.md) for the released v2 baseline, 35-photo inventory, integration checklist and next-session prompt. The entries below preserve earlier session records.

## 1 December 2026 — Task 10

The client supplied the Level 1 MP3, 35 printed lyric lines and seven official Level 2 sentences. The original 139.160-second recording and all supplied text are integrated on `v2`. The starting tree was clean at `eaa07d0`, one commit ahead of the local remote-tracking branch.

The [Task 10 implementation report](TASK-10-REPORT.md) lists every changed file, cue, illustration, explanation, example and acceptance check. Timings come from local acoustic alignment and independent word-timed transcription. All cues remain subject to listening approval, especially the final chorus and apparent second closing chant. The client's printed wording is preserved.

The seven bridge prompts now wrap beneath the deck previews. All 42 wrong-choice hints, seven fallback hints, seven explanations and 14 examples are developer-authored. Ask the client about the single-answer treatment of AND/SO and BUT/YET. Sound and progress keep the existing preference keys. Level 3 content matches the baseline.

Baseline analysis was clean and 332 tests passed. After integration the analyzer was clean, 340 tests passed and the signed release APK built. Offline API 36.1 emulator checks covered native song audio, synchronized captions, volume persistence, the complete seven-bridge writing sequence and the travelogue ending. The detailed matrix distinguishes the release builds and outstanding physical-device listening check.

Pending client decisions include cue and wording approval, the educational drafts, song attribution and distribution permission, Level 3 photos and caption approval, and the earlier grade, delivery, credits, art/logo, sound and comma-rule questions. No release was published.

## 3 November 2026 (afternoon)

**State of `v2`:** pushed to `origin/v2` with nothing uncommitted. `flutter analyze` is clean and 331 tests pass. The release APK on the [v0.2.0-test.1 release](https://github.com/afjk-x3/bridgeit/releases/tag/v0.2.0-test.1) (`BridgeIt-v0.2.0-test1.apk`) was replaced with a build of `1c3f200`. It is signed with the release key, so it installs over last night's build. The version is still `0.2.0+2`, the tag still points at its older commit, and the release notes don't mention this session's changes.

**Next step:** unchanged, client task 10 when their files arrive on 7 November (see below). Before sending the progress report, add this session's changes and ask the client to confirm the comma rule and approve the new logo.

**Done this session** (commits `68e7cef`, `a6775cf`, `be5ac47`, `1c3f200`):
1. **Logo** (`assets/images/logo.svg`): the owner's Gemini-made SVG traced from the client's resent logo (Google Drive), keeping their wordmark (the `3`-like B, the lunate `Є`). I fixed its ring weave: every arc endpoint now sits on its 30×24.5 ellipse (orange cx 309.5, teal cx 262.5, cy 127.5), so the orange arch redrawn over the teal has no seams. The letters use `C` curves; the owner preferred them to my H/V/A-only version. No `<mask>` or `<filter>` (flutter_svg).
2. **Level 2 story:** a new driver's-view `scenes/broken_bridge.svg` fills the screen behind the bubbles. "Oh no!…" is a white bubble with navy text (new `SpeechBubble.color`); "To cross…" is navy (`strong`).
3. **Deck railing removed** from `BridgeScene`; the main cables now end on the slab.
4. **One bridge everywhere:** `BridgeStrip` now shows `BuiltBridge` (in `bridge_scene.dart`), the same painters in their built state with no words. `bridge_strip*.svg` and `tool/bridge_art/` are deleted. The car loops on Start, Welcome and Level 3 "crossed" (6 s a lap) and stays still under reduce motion or a screen reader.
5. **Welcome on every Play:** a returning student sees "Hi, <name>!" and Next goes to the menu; a new student still gets the form.
6. **Travelogue comma rule kept:** a conjunction counts only with a comma before it and a full clause on each side. A comma-less clause join now shows greyed, without counting; both sides must pass the clause check as `ok`, so "rode and arrived" stays unmarked. The owner agreed; **the client hasn't confirmed it**.
7. **Map Drive button:** it locks once the car sets off. It used to stay enabled, and repeat taps restarted the drive.
8. **Back from the travelogue** (app bar or phone) goes to its instructions; the draft is kept.
9. **Place held after one montage pass:** Map hides and only Next shows. The place id and the draft are saved under prefs key `level3_resume_v1` (`ResultsStore.level3Resume`). Reopening Level 3 goes straight to the instructions until the travelogue is submitted, which clears the key.
10. **Instructions screen:** a numbered "Your entry needs" card (5 to 7 sentences; at least 4 conjunctions, shown as FANBOYS chips; a comma before each, with an example where the comma is orange and "but" is the editor's counted green). The five topics are bold teal.
11. **Montage timer** uses `AnimationBehavior.preserve`. Under the phone's reduce-motion setting, Flutter had been running it 20× faster, so each picture flashed past.

**Open from this session:**
- The Level 3 "crossed" bubble still says "Thank you, Bridge Builder!" rather than the student's name; the owner may want that too.
- The Wireframes v3 canvas doesn't show the driver's-view Level 2 story, the new instructions card, the hidden Map after a pass, or the removed railing.
- The client hasn't approved the new logo.
- The round "≡" button over the guide while typing on the emulator is Android's, not the app's.

**Testing notes from this session:**
- `test/support/pump_app.dart` now turns on reduce motion for every app test, because the looping car would stop `pumpAndSettle` from finishing. Anything timed that must not speed up under reduce motion needs `AnimationBehavior.preserve`.
- `openMenu` taps Play, then Next past a returning student's greeting. A new student stays on the greeting.
- **Emulator** (`Medium_Phone_API_36.1`, `emulator-5554`): `flutter run -d emulator-5554` from a terminal tab worked this time, including first launch. adb is at `$LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe`. Drive the app with `adb shell input tap X Y`; screen pixels are 1.2× the 900-wide screenshots. In Git Bash, prefix `adb pull /sdcard/...` with `MSYS_NO_PATHCONV=1` and give a Windows-style local path. Local `sleep` is blocked, so wait with `adb shell sleep N`.
- The emulator's progress has a profile (Ana), Level 3 completed, and Saud Beach held with an empty draft.

## Earlier on 3 November 2026

**Next step:** client task 10 when their files arrive on 7 November (the 7 Level 2 sentence pairs, the song MP3 and the lyric timings). Then send the client [client/BridgeIt-Progress-Report-2026-11-03.md](client/BridgeIt-Progress-Report-2026-11-03.md). It lists what changed and what we still need from them.

**Done this session**, each with its plan and a git-ignored ledger of rulings under `.superpowers/sdd/<plan>/progress.md`:
1. **Design review fixes** ([plan](superpowers/plans/2026-11-03-review-fixes.md), spec [design-review/DECISIONS.md](design-review/DECISIONS.md)): 13 tasks, `a0f3310`–`a368443`.
   - readable disabled buttons; 14 px minimum text
   - clearer headers; all seven MatchIt rows fit
   - Quick Facts writing comes straight after the first sentence
   - a wrong piece stays in the gap with a hint about what it does
   - live sentence checklist; travelogue keyboard room and a Submit label that says what's missing
   - song player inside the lyrics card; montage header, dots and Map button
   - clauses on the bridge deck; the map rebuilt north to south
2. **One bridge everywhere** ([spec](superpowers/specs/2026-11-03-shared-bridge-design.md), [wireframe plan](superpowers/plans/2026-11-03-shared-bridge-wireframe.md), [app plan](superpowers/plans/2026-11-03-shared-bridge-app.md)):
   - Wireframes v3 version 44 has a "Bridge sheet" board showing every state.
   - In the app, `BridgeScene` draws it. Each accepted sentence becomes a numbered pier ("1 · for", "2 · because"), with the sentences in a caption.
   - `BridgeWobble` shakes the deck until the piers are in. It stops under reduce-motion or a screen reader.
   - Start, Welcome and Level 3 "crossed" show `BuiltBridge`, the same painters in their built state with no words. The car loops across on all three and stays still under reduce motion.
3. **Owner feedback after that:**
   - The Ending keeps its road and car.
   - The map hint line on Level 3 "crossed" is gone.
   - Wrong tries crack the left, then the right tower support; the third collapses the deck and the car falls in.
   - The car sits on the deck between the towers. The railing was later removed.
   - "1 try left" wording.
   - The small car has light wheel rims, so it shows on navy.
   - The map spreads its stops to fit the screen (no scrolling on a standard phone).
   - The MatchIt board keeps one height.
   - The MatchIt instructions match Wireframes v3.

**Not done / open:**
- **The Wireframes v3 canvas is behind the app** on the Ending (road), the cracked supports and falling car, and the map hint removal.
- **Deferred minors** (each in a ledger):
  - The hint reads "'for'  Another example" when a conjunction has no MatchIt function.
  - Checklist ticks fail around quote marks.
  - The map doesn't follow the driving car.
  - `saveLevel1Plays` isn't awaited.
  - Pier tags are 13 px, and a long tag is clipped at large text sizes.
  - The deck repaints every frame while shaking.
  - Hangers dangle in the collapsed state.
- **Watch when the client's sentences arrive:**
  - Bridge clauses longer than two lines end in "…" on the deck.
  - The second pier's tag shows the Quick Facts word found in that sentence.
- **Docs still mention the deleted `assets/images/map.svg`:** `docs/DEV-PRD.md` and `docs/art-review/BRIEF.md`.
- **Graphify MCP:** added to `~/.claude.json` (backup at `~/.claude.json.bak-graphify`). It isn't verified, since it needs a Claude Code restart. The `claude` CLI isn't installed on this machine.

**Testing notes:**
- **Level 2 widget tests** turn on reduce-motion in their `_open` helper, because the looping shake never lets `pumpAndSettle` settle.
- **Real Nunito in some tests:** a few tests load real Nunito, because the test font's square glyphs make chips and cards about twice as tall as on a phone.
- **Emulator walks:** `uiautomator dump` fails while the deck shakes or the montage plays, so tap those screens by position. The walk scripts are in the session scratchpad and aren't kept.

**Wireframes v3** (Design canvas): https://claude.ai/artifact/Q2sTzJQrY9WSmuxZHLCU5w, version 44, 21 boards (20 screens and the Bridge sheet). Local source is the session scratchpad `v3/project/*.dc.html`; a new session should read the boards from the artifact (`Artifact` action `read` with `path`). The owner edits the canvas too: always read the latest version before publishing. The owner asked to remove the 10 extra boards drawn for app-only steps; don't redraw them unasked.

**Design review:** DeepSeek, Opencode and Gemini reviewed `docs/design-review/pairs/` (app left, wireframe right). Summary and accepted fixes are in DECISIONS.md. Wireframe changes listed there are **not approved yet**.

**Things learned this session:**
- On the emulator, use the **release** build (`flutter build apk --release`). The debug build freezes on the first launch of a freshly booted emulator, which looks like a crash.
- `run-as` only works with the debug build, so prefs can't be injected into the release build; walk the app as a student instead (unlock codes `BRIDGE2`, `BRIDGE3`).
- `uiautomator dump` fails while the montage animates; tap its buttons by position.
- The emulator ran out of storage once; `adb uninstall com.bridgeit.bridgeit` then install fixed it (wipes saved progress).
- Button `textStyle` in the theme must set `fontFamily: 'Nunito'`, or buttons fall back to the system font.
- `node` is available; Python is not. Long Node scripts are safer written to a file than passed through a Bash heredoc.

**Owner preferences:** no Claude attribution in commits; commit and push only when asked; the guide stays small at the wheel of the blue sedan (head inside the front window); pieces carry their comma (", for"); main buttons navy with white text; Ending follows the client's layout and keeps its header. Write a handoff like this one before the owner's usage limit runs out.

---

# Older notes (1 November 2026)

## Where things stand

- **Phase 1 is done** and on `main` (3 levels, unlock codes, 91 tests, CI). See [PROJECT_NOTES.md](PROJECT_NOTES.md).
- **The client sent new screens** (Canva, 39 pages) that change all three levels. We reviewed them with the client and collected their decisions (below).
- **Branch `ccr-44e736fd-ezneqa`** was squashed into `main` as `4220a7d` and deleted.
- **v2 work lives on branch `v2`**, pushed to `origin/v2`. `main` was fast-forwarded to `v2` on 24 December 2026. All three levels are playable on `v2` with placeholder art.
- **Done on `v2`:** task 1 (schema v2), the vector logo, the waving character, task 2 (theme, Start, Welcome + profile, menu, journey sheet), task 3 (Level 1: silent song player, play counter, sing-along card, MatchIt), task 4 (`SentenceChecker`, clause check, `assets/lexicon/verbs.txt`; used by a screen from task 6), task 5 (`SpellChecker`, `assets/lexicon/words.txt`), task 6 (Level 2: 7 bridges, Cross the bridge, collapse, writing steps, Quick Facts, foundations, resume), task 7 (Level 3: toll gate, map, montage, `TravelogueAnalyzer`, editor, ending), task 8 (`ActiveTimer`, `results_v1`, PDF report, Send my answers). task 9 (art). Next is task 10, when the client's files arrive.
- **Deadline: 21 November 2026.** About 14 working days remain against 26–34 days of estimate, so cut polish first. Client files are due 7 November.
- **Local checks:** `flutter analyze` is clean and 257 tests pass.
- **Client notice:** `docs/client/BridgeIt-Checker-Changes.md` lists the checker changes and four client decisions. Stricter grammar rules (dependent clauses, *nor*) need the client's OK, since they originally asked for no grammar checks.

## External links

| What | Link |
|---|---|
| Client's Canva screens ("Copy of Copy of BridgeIt Pre-design", 39 pages, unchanged since review) | https://www.canva.com/design/DAHZjd55fu8/p0PZxKDnszexy83KQX9uVg/edit |
| Design review doc (first version, our questions only) | https://docs.google.com/document/d/1mXcJ-6O4Gjt0_UDbLQ4-eMk2aNDPdoc6QGyQsIKUY64/edit |
| Review doc with the client's answers (red text) and our section 6 "Our response to your answers" | https://docs.google.com/document/d/1ZXLgK5SrEQVZvbRLed0KoF2ESCxlD22DekcuNGsjCdg/edit |

The client marks answers in **red text** in the Google Doc. Don't edit the client-facing docs unless asked.

## Client decisions (final)

| Topic | Decision |
|---|---|
| Look | Their Canva screens, colors from the logo. **Full permission on the art: we make it**, including redrawing the logo, because they can't provide a sharp one |
| Level 1 | Song must be played 3 times (counter); sing-along card; then MatchIt (drag **or** tap). On Submit, right pairs stay, wrong go back. Can return to the song without replaying 3 times |
| Level 2 | **7 bridges**, one per FANBOYS. Wrong pieces fade; 3 wrong tries → bridge collapses, that bridge restarts. Each bridge strengthened with student-written sentences: one with the conjunction + one with a similar word (Quick Facts). *nor*/*or*: one sentence only. **12 written sentences total.** Continuous road ending at the toll gate |
| Sentence input | **One free-text box**; student writes the whole sentence including the conjunction. A sentence becomes a bridge foundation only if it passes the checks |
| Checking | Simple offline checks (word, punctuation, clause on both sides, capital/end mark, not copied) **+ spelling warning** (underline, not blocking). No grammar/meaning checks. Their focus: FANBOYS joining **independent clauses** |
| Quick Facts word lists | Confirmed as suggested: for → because, since, as · and → moreover, in addition, furthermore · but → however, although · yet → nevertheless, even though · so → therefore, as a result. Linking words take `; … ,`, joining words take no comma. We loosened this on 2 November (see the client notice, changes 7–9); the client has not approved it yet |
| Level 3 | Toll gate is a story scene (codes entered in the **menu**). Map with 7 places, student chooses **one**. Montage: **5 pictures** per place, **captions**, simple background music. Travelogue: **5–7 sentences**, **at least 4** coordinating conjunctions joining clauses, no app help |
| Map icon | Shows the journey so far |
| Answers to teacher | **"Send my answers"** button → **PDF** via the share sheet (Messenger, email, Drive, Bluetooth). App stays fully offline |
| Report contents | Written sentences, travelogue, MatchIt results, wrong tries per bridge, time spent |
| Privacy | Covered by the study; names in the report are fine |
| Music | Free licensed placeholder (pick something nice); use theirs if they send it |
| Captions | Our placeholders in PRD Appendix A; client to approve/replace later |

## Waiting on the client (due 7 November)

- The 7 Level 2 sentence pairs with explanations and hints
- Song MP3 + the start time of each lyric line

Nothing else is coming from the client. Unlock codes stay `BRIDGE2` / `BRIDGE3` unless they send others.

Still unanswered: grade level, teacher-guided or self-paced, sound effects, approval of the redrawn logo and our art.

## Our proposals not yet confirmed by the client

- The place scene keeps the Canva "Map" button so students *may* view more places; the travelogue opens after the first. Ask whether they meant only one place.
- A finished level can be replayed; the report keeps the **first** completed attempt.
- Sound on/off button (built 21 November: `SoundSettings`, `SoundButton` in the level app bar, mutes by volume 0); montage Skip after one full pass (Next already does this, no separate button); name/section max 40 characters.
- Typo fixes in the screens (PRD Section 9). The client never ticked them.
- The welcome form line "Before we go, who is helping me today?" is our wording.
- The code box stays visible while any level is locked, though Canva hides it on the first menu screen, so a teacher can always unlock early.

## Technical notes

- `assets/images/logo.svg` and `girl_wave.svg` are hand-written vector files. Both render in `flutter_svg`, including `<use>`, clip paths and gradients. Don't add `<filter>` or `<mask>`.
- The logo's bridge gets dense below about 64 px, so the app icon needs a simplified icon-only version.
- `girl_wave.svg` keeps head, arms and body in separate groups, so new poses reuse the same parts.
- Draggables must sit outside any scroll view that can overflow, or the scroll takes the vertical drags. `MatchItBoard` scrolls only its slots for this reason.
- Logo colors: navy `#183870`, teal `#309090`, light teal `#80C0A8`, orange `#D88858`. Navy on orange is 4.1:1, so use it only for large bold text.
- Docs still naming `logo_placeholder.svg`: `README.md` (Where things live), `PROJECT_NOTES.md` step 5, the phase 1 plan.
- `docs/client/BridgeIt-PRD-v2.pdf` is still PRD v2.0. `docs/PRD.md` is v2.1, so rebuild the PDF before sending it to the client.
- `pdf`, `share_plus` and `path_provider` are in and pinned. `appVersion` in `answer_report.dart` must match `version` in `pubspec.yaml`.
- Estimate: 30–39 working days in total, with art added as task 9. Tasks 1–9 can run on placeholders.
- No Claude attribution in commits or PRs.

## Art (task 9 done)

Drawn: `scenes/drive.svg` (Level 1 background), the suspension bridge and blue car (`_ScenePainter`, `_CarPainter`), `map.svg`, `icon.svg` with the launcher PNGs rendered from it, `girl_drive.svg` and `girl_journal.svg` (Level 3 story), and one picture per lyric line in `lyrics/`. `map.svg` pins follow Canva's layout, not real geography, and sit on its road, so move them together. The Welcome screen and the ending keep `girl_wave.svg`, since she is greeting and saying goodbye there.

The lyric pictures are set per line in `levels.json`, so keep each `image` when the client's timings replace the placeholder lines.

Photos and music are in, with sources in `docs/MEDIA-CREDITS.md` and the in-app Credits. Commons has only one photo of the Currimao rocks, so that place's set and captions mostly show the beach; the client should send better ones.

An unfinished travelogue is lost on back; only a submitted entry is saved.

Student spelling is American, which matches Philippine English and `words.txt`.

## Next steps

1. When the client's files arrive on 7 November, swap in the song, timings and sentences (task 10).
2. Send the client `docs/client/BridgeIt-Checker-Changes.md` and rebuild `BridgeIt-PRD-v2.pdf` from `PRD.md` v2.1.
3. Update `PROJECT_NOTES.md` status and the old `logo_placeholder.svg` references, and delete this file when it's no longer needed.
