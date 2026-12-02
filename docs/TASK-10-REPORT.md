# BridgeIt Task 10 implementation report

1 December 2026 · Local branch `v2` · Baseline `eaa07d0`

## A. Implementation summary

The offline app bundles the original client recording and displays all 35 supplied lyric lines in order, including every printed chorus. All seven official bridges use the client's designated answers. The new explanations, hints, fallback prompts and examples are developer drafts for client review. The printed lyrics teach word, phrase and clause coordination. The bridges teach independent clauses.

The recording decodes to 2,226,560 mono samples at 16 kHz for analysis, giving **139.160 seconds**. The source file, repository asset and APK asset are identical: 3,237,545 bytes, SHA-256 `353b800139797ff096c60913a053bf40489c44e6a10c605066a6211f6d0d2d7d`. The existing Flutter asset directory declaration bundles the song. Playback in the app uses the original MP3.

## B. Modified files

| File | Reason |
|---|---|
| `assets/audio/theme_song.mp3` | Original client recording. |
| `assets/content/levels.json` | Audio path, client lyrics and cues, contextual illustrations, official bridge pairs and developer feedback. |
| `assets/lexicon/words.txt` | Include the classroom names Ana, Ben, Elizabeth and Santos, and the title Mr, in the offline spelling vocabulary. |
| `lib/game/lyric_sync.dart` | Represent instrumental lead-in with no active lyric. |
| `lib/screens/level1_screen.dart` | Show upcoming lines during the lead-in and select the current lyric from playback position. |
| `lib/widgets/song_player.dart` | Ignore late position events after completion and guard native audio setup after disposal. |
| `lib/screens/level2_screen.dart` | Include both authored examples in the writing hint. |
| `lib/widgets/bridge_scene.dart` | Add a wrapping copy of the exercise beneath the two-line deck previews. Fit the built conjunction in its slot. |
| `lib/widgets/bridge_gap.dart` | Keep the selected conjunction legible inside the existing fixed slot. |
| `test/content/content_repository_test.dart` | Validate bundled assets, lyric count, illustrations and complete bridge feedback. |
| `test/game/lyric_sync_test.dart` | Check the boundary before the first sung line. |
| `test/screens/level1_screen_test.dart` | Exercise the new cue boundaries, all long lines at 200% text and existing replay rules. |
| `test/support/pump_app.dart` | Allow Level 1 widget tests to advance the real cue sheet with a silent clock. |
| `test/screens/level2_screen_test.dart` | Check each full prompt, hint and explanation at 320 × 640 and 200%, exercise both examples and copy detection. |
| `docs/MEDIA-CREDITS.md` | Record the client's delivery and outstanding attribution and permission details. |
| `docs/HANDOFF.md` | Record the current implementation, validation and decisions. |
| `docs/TASK-10-REPORT.md` | Detailed timing, educational and acceptance evidence for the owner. |

## C. Lyric synchronization

Local transcription with Whisper produced word timestamps without a supplied transcript. A separate English CTC acoustic model scored frames every 20 ms. A monotonic alignment matched the printed lines against those scores. For lines 27–29 and 33–35, the CTC alignment was weak or drifted into the outro, so the displayed cues use the independent transcription's word starts. These are machine-derived onset candidates. Neither method establishes exact human-perceived onset in a music mix. All 35 need a listening pass for final sign-off. The first line is previewed during the intro and becomes current at 1,060 ms. The final line remains current through the outro.

**Recording differences for review.** The transcription found the supplied sections in order and no spoken section headings. It detected an additional spelling of FANBOYS around 129,600–132,720 ms after the first closing chant. That first chant was decoded as “A-N-B-O-Y-S-O”, and a low-confidence token “you” appeared near 135,040 ms. The missing initial F, trailing syllables and outro word are uncertain. The final supplied caption covers both apparent chants. No extra client wording was inserted.

The recognizer also heard “the smooth success” in the refrains (6, 18, 30), omitted “it” on line 9 and “adds” on line 10, and gave uncertain words around “not that too” / “But shows” (11–12), “hear them say” (31), and “FANBOYS” (34). Phonetic matches such as “reigned” for “rained” do not establish a wording change. Review these passages against the recording before approving edits to the printed script.

Illustration names below are existing files under `assets/images/lyrics/`. A dash means no illustration. Verification labels describe the source of the cue, not client approval.

| # | Printed lyric | Start (ms) | Illustration | Timing evidence |
|---:|---|---:|---|---|
| 1 | When two ideas are ready to meet, | 1060 | — | CTC acoustic alignment |
| 2 | A little joining word makes them complete. | 4800 | — | CTC acoustic alignment |
| 3 | Words, phrases, clauses—side by side, | 8660 | — | CTC acoustic alignment |
| 4 | FANBOYS helps them take the ride! | 12420 | — | CTC acoustic alignment |
| 5 | F-A-N-B-O-Y-S! | 16560 | — | CTC acoustic alignment |
| 6 | Join ideas with a smooth success! | 20100 | — | CTC acoustic alignment |
| 7 | Coordinating conjunctions, hear them say: | 23100 | — | CTC acoustic alignment |
| 8 | We join equal parts in every way! | 27240 | — | CTC acoustic alignment |
| 9 | For gives a reason, it tells us why, | 31360 | for.svg | CTC acoustic alignment |
| 10 | And adds ideas, side by side. | 34160 | and.svg | CTC acoustic alignment |
| 11 | Nor says "not this, and not that too," | 37840 | nor.svg | CTC acoustic alignment |
| 12 | But shows contrast between the two. | 41480 | but.svg | CTC acoustic alignment |
| 13 | Or gives choices—you choose one way, | 44900 | or.svg | CTC acoustic alignment |
| 14 | Yet shows contrast, come what may. | 48320 | yet.svg | CTC acoustic alignment |
| 15 | So shows results, what happened then— | 51720 | so.svg | CTC acoustic alignment |
| 16 | F-A-N-B-O-Y-S again! | 55980 | — | CTC acoustic alignment |
| 17 | F-A-N-B-O-Y-S! | 59860 | — | CTC acoustic alignment |
| 18 | Join ideas with a smooth success! | 63980 | — | CTC acoustic alignment |
| 19 | Words and phrases, clauses too— | 67400 | — | CTC acoustic alignment |
| 20 | FANBOYS helps connect them through! | 71240 | — | CTC acoustic alignment |
| 21 | I stayed home, for it rained all day, | 75100 | for.svg | CTC acoustic alignment |
| 22 | I sang a song, and danced away. | 78580 | and.svg | CTC acoustic alignment |
| 23 | I won't shout, nor will I fight, | 81500 | nor.svg | CTC acoustic alignment |
| 24 | I wanted to play, but I had to stay, | 85040 | but.svg | CTC acoustic alignment |
| 25 | You can read or write tonight. | 89620 | or.svg | CTC acoustic alignment |
| 26 | It was getting late, yet I wanted to play. | 92220 | yet.svg | CTC acoustic alignment |
| 27 | I finished my work, so I could play, | 95440 | so.svg | Whisper word timing; check manually |
| 28 | FANBOYS connects our words each day! | 99040 | — | Whisper word timing; check manually |
| 29 | F-A-N-B-O-Y-S! | 105040 | — | Whisper word timing; check manually |
| 30 | Join ideas with a smooth success! | 108500 | — | CTC acoustic alignment |
| 31 | Coordinating conjunctions, hear them say: | 111660 | — | CTC acoustic alignment |
| 32 | They join equal parts in every way! | 115640 | — | CTC acoustic alignment |
| 33 | Words and phrases, clauses too— | 118880 | — | Whisper word timing; check manually |
| 34 | FANBOYS helps connect them through! | 122080 | — | Whisper word timing; check manually |
| 35 | F-A-N-B-O-Y-S! | 126600 | — | Whisper word timing; check manually |

## D. Level 2 content

Each exercise reconstructs the supplied sentence with exactly one comma from the conjunction piece. Every sentence contains two clauses with a subject and a finite verb. The client supplied the sentence and target. All other wording below awaits client approval. Each bridge has feedback for all six other FANBOYS words and a fallback prompt. Alternative interpretations leave the designated answer unchanged.

### 1. FOR

**Client sentence.** Elizabeth closed the windows, for the noise outside was disturbing the class.

**Explanation.** 'For' introduces the reason Elizabeth closed the windows: the noise was disturbing the class.

**Hint coverage.** AND, NOR, BUT, OR, YET, SO (6/6). Fallback: What made Elizabeth close the windows?

**Examples.**

1. We took our umbrellas, for dark clouds filled the sky.
2. I spoke softly, for my brother was asleep.

**Review.** The second clause supplies the reason for closing the windows. An additive reading with AND would leave that reason implicit. SO reverses the intended direction.

### 2. AND

**Client sentence.** The teacher distributed the activity sheets, and the students began answering the questions.

**Explanation.** 'And' adds the students' action to the teacher's action. We learn what happened next.

**Hint coverage.** FOR, NOR, BUT, OR, YET, SO (6/6). Fallback: Which word lets you tell both actions in order?

**Examples.**

1. Ana drew the map, and Ben wrote the names.
2. We washed the dishes, and our cousins swept the floor.

**Review.** AND marks a sequence. SO is also plausible if receiving sheets enabled the students to begin.

### 3. NOR

**Client sentence.** Mr. Santos did not submit his assignment, nor did he explain his reason for being late.

**Explanation.** 'Nor' adds a second thing Mr. Santos did not do. After 'nor', we say 'did he explain'.

**Hint coverage.** FOR, AND, BUT, OR, YET, SO (6/6). Fallback: Which word pairs the first negative with 'did he explain'?

**Examples.**

1. The bell did not ring, nor did the clock chime.
2. We did not miss the bus, nor did we arrive late.

**Review.** The negative first clause and auxiliary–subject inversion in ‘nor did he explain’ form a grammatical negative continuation.

### 4. BUT

**Client sentence.** I wanted to join the competition, but I had another important commitment.

**Explanation.** 'But' contrasts the speaker's wish to join the competition with a commitment that got in the way.

**Hint coverage.** FOR, AND, NOR, OR, YET, SO (6/6). Fallback: Which word sets the wish against the obstacle?

**Examples.**

1. I looked for my pen, but my bag was empty.
2. We planned to play outside, but the rain began.

**Review.** BUT expresses a conflict between a wish and a commitment. YET can also introduce that contrast.

### 5. OR

**Client sentence.** You may work with your classmates, or you may complete the activity independently.

**Explanation.** 'Or' presents two ways to complete the activity. You can choose to work with classmates or work alone.

**Hint coverage.** FOR, AND, NOR, BUT, YET, SO (6/6). Fallback: Is the student being offered a choice?

**Examples.**

1. We can walk to school, or we can take the bus.
2. You may draw a picture, or you may write a story.

**Review.** OR presents two available ways to work. AND would describe permission for both activities rather than offering the intended choice.

### 6. YET

**Client sentence.** The boys at the back found the lesson challenging, yet they actively participated in the classroom discussion.

**Explanation.** 'Yet' highlights a surprise: even though the boys found the lesson difficult, they took an active part.

**Hint coverage.** FOR, AND, NOR, BUT, OR, SO (6/6). Fallback: Which word emphasizes that the boys participated despite the difficulty?

**Examples.**

1. The puzzle was hard, yet my sister solved it quickly.
2. The path was steep, yet we reached the top before lunch.

**Review.** YET emphasizes participation despite difficulty. BUT also expresses grammatical contrast.

### 7. SO

**Client sentence.** The electricity went out, so the students continued their discussion outside.

**Explanation.** 'So' introduces the result of the power cut: the students moved their discussion outside.

**Hint coverage.** FOR, AND, NOR, BUT, OR, YET (6/6). Fallback: What did the students do as a result of the power cut?

**Examples.**

1. Our rice was ready, so we set the table.
2. I left my ruler at home, so my friend lent me one.

**Review.** SO presents the move outside as a consequence of the outage. AND can narrate the events. YET could emphasize persistence despite the outage.

## E. Validation

| Check | Actual result |
|---|---|
| Starting state | Clean `v2` at `eaa07d0`, one commit ahead of the local `origin/v2` reference. No repository `AGENTS.md` found. |
| Baseline `flutter analyze` | `No issues found! (ran in 82.4s)` |
| Baseline `flutter test` | `00:22 +332: All tests passed!` |
| Final `flutter analyze` | `No issues found! (ran in 112.6s)` |
| Final `flutter test` | `00:36 +340: All tests passed!` |
| `flutter build apk --release` | `Built build\app\outputs\flutter-apk\app-release.apk (69.1MB)`. APK is 72,474,468 bytes. SHA-256 `c965ce62c1c5477f19b9276c5bef3fd0cd7a78bf7c9cc70e07a2f614e4a8c330`. |
| APK and source content | Opened the release ZIP. The bundled JSON equals the workspace JSON. The MP3 equals the original. Seven referenced SVGs are present. Verified 35 printed lines, increasing in-range cues and all seven reconstructed sentences against separate copies of the supplied text. |
| Gameplay data | Compared parsed content with the baseline. MatchIt, unlock codes, Quick Facts, writing rules and the entire Level 3 object match. Seven places still have five pictures each. |
| Readability | Widget rendering with Nunito at 200% text covers all 35 lyrics at 360 × 640 and all seven exercises at 320 × 640. The deck still uses short previews. The full sentence wraps below it. The emulator screenshots show all seven prompts. |

## F. Runtime acceptance matrix

Two temporary Android API 36.1 emulator instances ran offline, with airplane mode enabled, Wi-Fi disabled and animator duration scale zero. The existing development emulator had a debug-signed installation, so Android rejected a release upgrade there. Fresh temporary user data allowed release testing without uninstalling the owner's app or clearing progress. Level 2 was played on the release candidate containing the official bridge data and layout. Its saved completion then survived an in-place upgrade to the final APK. Level 1 and Level 3 ran on the final APK.

| Acceptance check | Status | Evidence |
|---|---|---|
| Start and play the MP3 offline | PASS | Android reported a started 48 kHz stereo music AudioTrack. The app clock advanced through 2:19. |
| Intro, verse and chorus changes, replay and outro | PASS | Sampled the Android accessibility tree throughout playback. All 35 current captions appeared within their configured interval at the clock's one-second display resolution. Widget checks exercised the intro and exact cue boundaries. The final caption remained through completion and replay returned to the start. |
| Three full plays under reduce motion | PASS | Three natural endings advanced the counter from 0/3 to 3/3. Next opened MatchIt. Screenshots captured each completion. |
| Mute and unmute while playing | PASS | Song track 1447 stayed started, changed from audible volume to Android's client-volume mute state, and returned to unmuted. Lyrics and clock advanced while muted. The counter stayed at 0/3 until the natural ending. |
| Shared preference and repeated toggles | PASS | Muted the montage, force-stopped the app, then reopened Level 1. Its song started muted. Seven more switches alternated the volume state while retaining the same single track, 1367. |
| MatchIt interactions, feedback and revisit | PASS | Dragged a function and tapped other functions into slots. Submitted two swapped answers, corrected them and reached Level 1 complete. Restarted the app and reopened MatchIt without repeating the song. |
| All seven bridges, feedback, collapse and restart | PASS | Submitted three wrong choices on bridge 1, retried it, and crossed all seven with the official answers. Exercised drag and tap. Captured all seven prompts, seven correct results and three wrong attempts. |
| Writing, Quick Facts, completion and persistence | PASS | Submitted all 12 sentences and reached Level 2 complete. The menu still showed Completed after the APK upgrade. Regression tests also exercise partial resumes, spelling, copy checks and stored result statistics. |
| Level 3 offline smoke | PASS | Unlocked Level 3 with its teacher code, passed the toll gate, opened the map and drove to La Paz. Observed photo and caption changes, Map during the first pass and Next afterward. Submitted a five-sentence travelogue with four conjunctions and reached the ending. Draft persistence is covered by automated tests. |
| Full text at larger accessibility sizes | PASS | Flutter rendering tests checked all seven wrapped prompts and feedback with real Nunito. The screenshot sheet shows all official exercises on Android at its default text size. |
| Physical-device listening and human approval of sung onsets | NOT RUN | Only emulators were connected. Native audio and caption logs establish playback behavior. Perceived audiovisual alignment, exact sung wording and speaker output still require a listener. |

Local QA screenshots and logs are in [build/task10-evidence](../build/task10-evidence/), including the [seven bridge prompts](../build/task10-evidence/all-bridges.png), [caption audit](../build/task10-evidence/caption-audit.txt) and [three-play result](../build/task10-evidence/song-three.png). These local build artifacts can be removed by Flutter clean.

## G. Remaining decisions

- Listen to the 35 cues on a phone, especially lines 27–29 and 33–35. Confirm the possible repeated outro chant, uncertain words and whether to add a separate repeat caption.
- Approve or amend the seven explanations, 42 choice-specific hints, seven fallbacks and 14 examples. Confirm how teachers should explain other valid conjunctions, especially bridges 2, 4 and 6.
- Supply the song credit, rights holder and permission details for distribution.
- Earlier decisions remain open, including logo and art approval, travelogue comma rule, montage photos and captions, grade level, self-paced or teacher-guided use, sound options, and credits names.

## H. Final verdict

**READY WITH LIMITATIONS.** The signed offline APK passed automated checks and emulator gameplay checks. The outstanding acceptance work is listening approval on a physical device and client approval of the recording differences, attribution and educational drafts. The work is local and uncommitted.
