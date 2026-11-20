# BridgeIt: handoff for ChatGPT

Use this to help the owner swap in the files the client is sending. You cannot see the repo, so work from what is written here and ask the owner to paste anything missing.

## The app

BridgeIt is an offline, English-only Android game built with Flutter. It teaches the seven coordinating conjunctions (FANBOYS: for, and, nor, but, or, yet, so) to Grade 8 students (about 13 years old) in the Philippines. It is for a client's classroom study. The deadline is 21 November 2026. The branch is `v2`.

Every sentence, hint, caption and lyric lives in one file, `assets/content/levels.json`. No text is written in Dart. Colors, fonts and art are ours; the client sends only the four things below.

## Sound

A speaker button in every level's app bar turns sound on or off. It mutes the Level 1 song and the montage music by setting the volume to 0, so the lyrics keep their timing. The choice is saved on the phone (prefs key `sound_on_v1`). The code is in `lib/progress/sound_settings.dart` and `lib/widgets/sound_button.dart`. After the client's song arrives, check on the phone that muting silences it and unmuting brings it back.

In the montage, Map shows during the first pass and turns into Next after it. Next is the skip, so there is no separate Skip button.

## What the client is sending

### 1. Theme song (music)

- File: save as `assets/audio/theme_song.mp3`.
- Then set `level1.audioAsset` in `levels.json` to `"assets/audio/theme_song.mp3"`. It is `null` now, and the player shows "Song coming soon" until it is set.
- Students must finish the song 3 times (`playsRequired`) before Level 1 moves on.

### 2. Lyrics with timings

- They go in `level1.lyrics`, a list of objects: `{ "startMs": 0, "text": "…", "image": "assets/images/lyrics/and.svg" }`.
- `startMs` is when that line appears, in milliseconds from the start of the song. The values must strictly increase, or the app refuses to load.
- Each line has an `image`: a small drawing of that conjunction in `assets/images/lyrics/<word>.svg` (for, and, nor, but, or, yet, so). Keep each line's image when you replace the text and times.
- The current lines are placeholders spaced 6 seconds apart:
  - 0 s: And is when we join similar situations
  - 6 s: For is when we give the reason why
  - 12 s: Nor is used when none chosen from the given option
  - 18 s: But is when two ideas clash
  - 24 s: Or is when we have a choice
  - 30 s: Yet is when the ending is a surprise
  - 36 s: So is when we show the result
- If the client's song has more or fewer lines, add or remove entries, and give every new line an `image` (pick the conjunction it teaches, or `null` for none).
- Turn the client's timestamps into milliseconds. 1:23.5 is 83500.

### 3. Level 2 sentence pairs

Level 2 has exactly 7 bridges, one per conjunction, each used once. Each one lives in `level2.bridges`:

```json
{
  "conjunction": "for",
  "left": "She went to bed early",
  "right": "she was tired.",
  "explanation": "'she was tired' explains why 'She went to bed early', so we use 'for'.",
  "hints": {
    "so": "'so' is used to show result or consequence.",
    "but": "'but' is used to show contrast between ideas."
  },
  "defaultHint": "That word doesn't connect these ideas. Think about how they relate.",
  "examples": ["I stayed home, for it was raining heavily."]
}
```

- `left` has no final punctuation. `right` ends with a full stop. The bridge piece carries its own comma (", for"), so do not put a comma at the end of `left`.
- `conjunction` is the correct answer, lowercase.
- `explanation` is shown after a correct answer.
- `hints` has one entry per wrong conjunction the student is likely to try. Each key must be a FANBOYS word other than the answer. A wrong word with no entry gets `defaultHint`.
- `examples` is a list of one or more extra sentences that use the conjunction.
- Both clauses must be full clauses, each with its own subject and verb. Do not use *for* as a preposition ("I studied for hours" is wrong for this game).
- Check each pair against the rules: *nor* needs a negative first clause and inverted word order in the second ("He does not like coffee, nor does he like tea"). *Yet* and *but* both show contrast, *yet* with a surprise. Flag any pair where two conjunctions could both fit.
- The language level must suit Grade 8 Filipino students. Prefer familiar settings (school, home, weather, food).

### 4. Montage pictures

Level 3 shows a montage of 7 places in Ilocos Norte, 5 pictures each, 35 in total. Pictures are already in place as free-licensed Wikimedia Commons photos, with sources in `docs/MEDIA-CREDITS.md`. The client's photos replace them.

Place ids and folders:

| Place | id | Folder |
|---|---|---|
| Laoag La Paz Sand Dunes | `la_paz` | `assets/images/places/la_paz/` |
| Burgos Lighthouse (Cape Bojeador) | `burgos` | `assets/images/places/burgos/` |
| Bangui Windmills | `bangui` | `assets/images/places/bangui/` |
| San Agustin Church of Paoay | `paoay` | `assets/images/places/paoay/` |
| Saud Beach, Pagudpud | `saud` | `assets/images/places/saud/` |
| La Virgen Milagrosa de Badoc Church | `badoc` | `assets/images/places/badoc/` |
| Pangil Coral Rock Formations, Currimao | `pangil` | `assets/images/places/pangil/` |

- Files are named `1.jpg` to `5.jpg` in each folder. Overwrite them in place and `levels.json` needs no path change.
- Use JPEG, at most 1080 px on the long side, to keep the APK small. Landscape suits the screen best.
- Each picture has a caption in `level3.places[].pictures[].caption`, one sentence. The current captions are ours. If the client's photos show something different, rewrite the caption to match what the photo shows.
- The Pangil (Currimao rocks) set is weak, since Commons had only one good photo, so the client's photos matter most there.
- Tell the owner to record the client's photo credits or permission in `docs/MEDIA-CREDITS.md`, and to remove any Commons photo that is no longer used.
- The montage music is `assets/audio/montage.ogg` ("Carefree" by Kevin MacLeod, CC BY 3.0). The client has not said they are sending a replacement. If one arrives, save it with the same name, or change `level3.musicAsset`.

## What to do when the files arrive

1. Put each file at the path above.
2. Edit `assets/content/levels.json` as described. Keep valid JSON: double quotes, no trailing commas, and escape any double quote inside a string as `\"`.
3. From the project root, run these two commands and report the output:
   - `flutter analyze`
   - `flutter test`
   The tests load `levels.json` and fail with an error that names the bad JSON path, so paste that path back if one appears.
4. Test on the phone: play the song once and watch each lyric line change on time, finish Level 2, then watch the whole montage.

## Rules that must not break

- Exactly 7 `matchIt` entries and 7 bridges, each FANBOYS word once. Exactly 7 places with 5 pictures each.
- Lyric `startMs` strictly increasing.
- Text uses plain quotes; keep the apostrophes in the existing style.
- Do not add packages. Do not edit Dart files to change content.

## Still open with the client

- Grade level was assumed to be Grade 8.
- The client has not approved the new logo or our art, or the travelogue comma rule (a conjunction counts only after a comma, with a full clause on each side).
- The sound on/off button is our own proposal; the client hasn't confirmed it.
- Not yet decided: sound effects, teacher-guided or self-paced use, names for the credits card.

## Where to look in the repo

- `docs/HANDOFF.md`: latest session notes.
- `docs/DEV-PRD.md`: build plan and the full `levels.json` schema (section 4).
- `docs/PRD.md`: the client's view of what the app does.
- `docs/MEDIA-CREDITS.md`: photo and music sources.
