# Kiyo architecture

How Kiyo is built. The product decisions are in [PLAN.md](PLAN.md). Sections marked M0 are settled by the risk checks.

## The parts

```
 on the PC (checked in CI)                          the phone
 +----------------------------------+         +-----------------------------+
 | content/  lessons as text        |         | Flutter app (app.kiyo)      |
 | tools/    check, helper letters, |  pack   |  lessons, practice, reviews |
 |           voice, clip checks,    +-------->|  (FSRS), letters, signs,    |
 |           mouth tracks, pack     | assets  |  characters and motion;     |
 |                                  |         |  progress in SQLite         |
 +----------------------------------+         +--------------+--------------+
                                                             | online only
                                        Google speech recognition (Speak and check)
                                        GitHub Releases (updates, family build)
```

- **Lessons** (`content/`): every phrase, dialogue, tip, letter set and sign as text files: the single source of truth.
- **Tools** (`tools/`, Python): check the lessons, generate the helper lines, voice the clips, check each clip, work out the mouth tracks, and pack everything for the app.
- **The app** (`app/`): one Flutter app for Android. All it teaches is inside it; only Speak and check and updates go online.
- No server, no accounts, nothing stored off the phone.

## Repository layout

```
kiyo/
  app/                    Flutter app (Android)
    assets/content/       packed lessons (made by tools/pack, committed)
    assets/audio/         voice clips (made by tools/voice, committed)
    assets/art/           SVG art: cast in parts, scene kit, props, path, badges
    assets/sfx/           feedback sounds
    lib/app/              shell, router, theme and motion tokens, l10n
    lib/core/             content, helper lines, audio, srs, db, speech, settings
    lib/art/              characters, scenes, particles, the motion set
    lib/features/         home, lesson, practice, review, letters, signs, settings, onboarding
    test/                 unit, widget and golden tests (key animation frames included)
    test_preview/         frame renders, contact sheets and preview clips (git-excluded)
  content/
    lessons/              one YAML file per lesson
    letters.yaml          letter sets and their sign words
    signs.yaml            the boards: kind, sign word, extra line
    cast.yaml             the characters: name, look, voice
    voices.yaml           the voice models and their settings
    sources.yaml          the sources phrases are checked against
    audio.lock.json       per clip: text hash, voice, check results (made by tools/voice)
  tools/                  Python: check, letters, voice, pack, with tests (voicing needs requirements-voice.txt)
  docs/                   PLAN.md, ARCHITECTURE.md, CONTENT.md (writing guide, M2)
  .github/workflows/      ci.yml, release.yml
```

## Lessons as data (M2)

Everything a lesson needs lives in `content/` as UTF-8 YAML. Ids are lowercase (`[a-z0-9-]`, dots between parts), unique across the course, and never change once shipped: progress and clips hang on them.

**`content/lessons/NN-<lesson id>.yaml`**, one file per lesson; `NN` sets the course order:

```yaml
id: hello                        # the lesson id
unit: first-words
title: {ta: ..., en: "Hello, thanks and sorry"}
scene: street                    # the scene kit it is set in (art from M3)
dialogue:                        # 4 to 8 lines, in order
  - {speaker: nuwan, phrase: hello.ayubowan}
  - {speaker: kavya, phrase: hello.ayubowan}
phrases:                         # the 6 to 10 phrases this lesson teaches, in teaching order
  - id: hello.ayubowan           # <lesson id>.<slug>
    si: ආයුබෝවන්                 # spoken Sinhala, NFC; a joiner only where Sinhala spelling needs one
    ta: வணக்கம்                  # the meaning in everyday Sri Lankan Tamil
    en: Hello                    # the meaning in English, plain ASCII
    tip: {ta: ..., en: ...}      # optional, one line each
    checked: [wiktionary, glosbe]    # at least two keys from content/sources.yaml
```

A dialogue line may use a phrase taught in an earlier lesson; every phrase is defined exactly once.

**`content/cast.yaml`**: who speaks, each with one voice, and the narrator who reads the phrase cards:

```yaml
narrator: kavya
cast:
  kavya: {name: {ta: ..., en: Kavya}, voice: f2, about: "the learner, a Tamil student"}
  nuwan: {name: {ta: ..., en: Nuwan}, voice: m2, about: "her Sinhala classmate"}
```

**`content/voices.yaml`**: the voice models (where to fetch them, file names, checksums, licence), how each is run (its noise scales) and its usual pitch. **`content/sources.yaml`**: the sources a phrase can be checked against (name, URL, licence).

**Checks** (`python -m kiyo_tools.check`, run in CI) refuse: a missing or malformed field; a duplicated or badly formed id; a speaker or phrase that doesn't exist; a lesson outside 6 to 10 phrases or 4 to 8 dialogue lines; fewer than two known sources; Sinhala text with Latin letters, stray joiners or characters the helper letters can't convert; Tamil text outside the Tamil block; English outside plain ASCII; and, unless `--no-audio`, a needed clip that is missing from the clip lock or was voiced from different text or settings.

**Packing** (`python -m kiyo_tools.pack`; `--check` in CI fails when the packed files are stale) writes compact JSON into `app/assets/content/`, with the helper lines, clip files, lengths and mouth tracks filled in, so the app never converts scripts or analyses audio itself:

- `index.json`: `{"version": 1, "lessons": [{"id", "unit", "order", "title", "phrases"}]}`, where `phrases` is the count.
- `lessons/<id>.json`: the lesson's fields, its `cast` (only the speakers it uses, with their voice) and each phrase as `{"id", "si", "ta", "en", "tip"?, "letters": {"ta", "en"}, "clips": {"<voice>": {"file", "ms", "mouth"}}}`. Dialogue lines point at phrases by id; the app plays the clip in the speaker's voice.

Letter sets and signs (`content/letters.yaml`, `content/signs.yaml`) join in M5.

## Helper letters (M0c)

Sinhala and Tamil are both abugidas (consonants carrying vowel signs) from the same family, so one table plus a few rules converts Sinhala to Tamil letters, and another to English letters:

- consonants with their built-in vowel, the vowel killer (al-lakuna) and the vowel signs, short and long;
- joined letters unpacked to their sounds: yansaya (consonant + ya), rakaransaya (consonant + ra), repaya (ra + consonant) and touching letters;
- the half-nasal letters (ng-g, n-d, m-b) written as a nasal plus the consonant;
- in the Tamil letters, க ச ட த ப always mean the hard sound; a voiced sound gets a small ³ after its syllable, following the convention Tamil already uses for Sanskrit words (தெ³ is "de"), and the "ae" vowels get a small ᵃ (கேᵃம is "kǣma"). Aspirated letters are written plain (spoken Sinhala doesn't aspirate them); ශ and ෂ become ஷ, ස ஸ, ජ ஜ, ං ங்; න is ந at the start of a word and before த, otherwise ன;
- English letters follow the everyday Sri Lankan way of writing Sinhala (th for the dental t, t for the retroflex one, w for ව), with a line over long vowels (ā ī ū ē ō) and æ, ǣ for the "ae" sounds. Doubled vowels were ruled out: Tamil readers take "ee" as ஈ.

The letter tables are data (`tools/letters/table.psv`, UTF-8) and the converter is plain code, so the rules can be read and changed without touching logic. A golden list (124 rows in M0, about 300 by M2) pins every rule. The app shows the generated lines and draws the marks small and in a softer colour.

## Voices and clips (M0a, M2)

- Two voices (picked in M0a): SinhalaVITS F2 "Sanuki" (`f2`, a woman) and M2 "Roshan" (`m2`, a man), VITS models from Dialog Axiata and the University of Moratuwa (MPL-2.0), run on the PC with Coqui TTS through the models' own Sinhala-to-Roman front end. `content/cast.yaml` gives each character one of them.
- **Needed clips:** one per dialogue line in its speaker's voice and one per taught phrase in the narrator's voice, de-duplicated by phrase and voice. Each is `app/assets/audio/<voice>/<phrase id>.ogg`: Opus, mono, silence trimmed, loudness evened, a few KB a phrase. Slow playback is the app's job (75%, pitch kept).
- **Voicing** (`python -m kiyo_tools.voice`, on the PC only) voices what is missing or stale. Its heavy dependencies are in `tools/requirements-voice.txt` and its models in `~/.kiyo/models` (never in the repo): each checkpoint is downloaded once, checked against its checksum in `content/voices.yaml`, scanned for unsafe pickle content, loaded weights-only, and kept as generator weights only.
- **How a voice says a phrase:** the voices were trained on punctuated sentences and often clip the last syllable of a phrase without a stop, while a full stop can lift a short word's pitch. So a statement is tried with a full stop, a comma and nothing at its end, and a question keeps its "?"; the lessons and the app keep the phrase as written. Each voice runs with the noise scales in `content/voices.yaml`, 0.3 and 0.2, lower than the models' defaults (0.667 and 1.0), which gave each clip its own rhythm and mood.
- **Each clip is picked from takes and checked:** each text above is voiced with seeds 1 to 8, and with seeds 9 to 16 when none of those takes is heard right. A take is heard by a Sinhala recognizer alone and, unless that was right, again after the carrier "මම කියන්නේ" said in the same voice (a short word is heard far better after a few words), its letters stripped from what was heard. Alone, a take is heard right when it gives exactly the phrase's Sinhala letters; after the carrier, when what was heard ends with them, since letters can stray from the carrier's last word. Its ending counts as heard when either hearing ends with the phrase's last two letters. Its median pitch (pyin) is compared with the voice's centre in `content/voices.yaml`, the median over its clips. The take kept is heard right, then has its ending heard, then the lowest character error rate (capped at 1, past which every letter was wrong), then the pitch nearest the centre; the search stops at a take heard right within 1.5 semitones of the centre. A clip not heard right is flagged for review. Loudness and peak are measured on every take.
- **Mouth track:** 30 frames a second, one digit per frame (0 closed, 1 small, 2 open, 3 wide), from the trimmed clip's loudness with a syllable pulse, so long vowels don't freeze the mouth open.
- **`content/audio.lock.json`** records every clip; CI never voices, it only checks the lock against the current text and settings:

  ```json
  {"version": 1, "clips": {"m2/hello.ayubowan": {"sha": "<first 16 hex of the sha256 of the clip's voicing>", "ms": 1240, "mouth": "0012332100", "heard": "...", "cer": 0.0, "lufs": -16.0}}}
  ```

  The voicing is `{"text": <the NFC Sinhala>, "voice": <the voice's settings, pitch centre included>, "voicing": <VOICING>}` as compact JSON with sorted keys, where `VOICING` in `tools/kiyo_tools/clips.py` goes up whenever the choice among takes heard right changes (a change that reaches only clips not heard right is voiced again for those with `--only`). So a clip goes stale when its text, its voice's settings or the way clips are voiced changes.

- A voice service key, if a later voice needs one, lives only on the PC or in GitHub secrets, never in the app or the repo.

## Motion and art (M0d, M3)

Playful and game-like, done properly: everything moves with purpose, and every piece is checked frame by frame.

- **Style:** flat vector art with rounded, geometric shapes and bold, friendly colours, set in everyday Sri Lankan places (a bus, a three-wheeler, a shop, a canteen, a campus). Kiyo's own cast and look, nothing copied.
- **The cast:** a few characters drawn in parts (body, head, eyes, brows, mouth shapes, arms) as SVG, so one drawing can blink, talk, point, cheer and look sad. Parts are shared across characters to keep the art consistent and the workload sane.
- **Scenes:** a kit of backgrounds and props per situation, combined by the lesson's `scene` instead of drawn one by one.
- **Drawing:** SVGs compiled ahead of time (vector_graphics), so the phone draws them fast, at any screen size, without blur.
- **Motion:** Flutter's own animation (controllers, springs, tween sequences, flutter_animate for sequences) and a small painter for particles (confetti, sparkles, the streak flame). No Rive or Lottie: both are authored in visual editors, while SVG and code can be written, rendered and tested by an agent.
- **The motion set:** a closed list of named motions with their timings and curves in `lib/app/motion.dart`: press (buttons squash and spring back), right (pop, tick, sparkle), wrong (shake, soft tint), progress (the bar fills with a shine), celebration (the cast cheers, confetti), streak (the flame counts up), unlock (a path node bounces open), idle (breathing, blinking), talk (mouth track), react (happy, thinking, sad). Widgets use these, never their own timings.
- **Talking:** while a dialogue clip plays, its speaker's mouth follows the clip's mouth track in step with the playback position; the listener idles and reacts.
- **Sound and touch:** short sounds for right, wrong and lesson done, picked with earshot, and a light haptic tap. Both can be switched off.
- **Reduced motion:** when the phone asks for less motion (`MediaQuery.disableAnimations`), every animation has a calm, static version: no bouncing, no confetti, characters still.
- **Performance:** smooth on a mid-range phone at 60 frames a second, and at 90 or 120 where the screen allows. Characters and particles sit behind repaint boundaries so they redraw alone; no expensive blurs or layers in loops; frame timings checked in a profile build.

**How the agent builds and verifies it:** a dedicated graphics and motion agent takes one piece at a time (a character, a scene kit, one motion). For each piece it writes the SVG or code, then a frame test that steps a fixed clock and renders key frames to PNG. From those it makes a contact sheet and a short silent preview clip (ffmpeg) in `test_preview/`, and checks the frames itself: shapes, spacing, timing, easing, nothing clipped, Tamil and large text intact. A few key frames become golden tests, so later changes can't break the art unnoticed. Claude reviews each piece before it is merged, and the slow-emulator timing check runs before each release.

## The app

- Flutter, Android only, `minSdk 26`, package `app.kiyo`, Tamil and English (gen-l10n, ARB files; Tamil first). Release APKs for 64-bit and 32-bit ARM; an app bundle for Play later.
- Feature-first: `lib/app/` (shell, go_router, theme and motion tokens), `lib/core/` (content loader, helper-line rendering, audio player, SRS, database, speech, settings), `lib/art/` (cast, scenes, particles, motions), `lib/features/<feature>/`. Cubits with Equatable state; package imports.
- **Content:** the packed JSON, read from assets one lesson at a time; read-only.
- **Progress** (drift, SQLite): lessons done, each phrase's review state, the daily log (goal, streak), settings. Included in Android's backup.
- **Reviews:** FSRS schedules each phrase. The day's reviews come before new lessons, capped so a missed week doesn't turn into a wall.
- **Audio:** bundled clips through just_audio, normal and slow; the playback position drives the talking mouths.
- **Practice:** each type is a widget fed by lesson data: listen and pick, build the sentence, listen and reply, read the sign, speak and check.
- **Signs** are drawn in Flutter from `signs.yaml` (board shapes, colours, the bundled fonts), so no photos are needed.
- **Speak and check:** Android's speech recognizer (Google) with the Sinhala locale. Matching ignores spacing, joiners and small slips, and accepts close attempts. Offered only when online; the microphone is asked for on first use, after a one-line notice that the voice goes to Google. Details in Speak and check (M6).
- **Reminder:** one local notification a day at the learner's time (inexact, so no exact-alarm permission).
- **Updates (family build):** once a day, or from Settings, the app checks the latest GitHub release with a light request and offers the new version with its size, without release notes. Nothing downloads until the learner taps Update; then the APK for this phone's processor downloads into the app's cache (`updates/`), the banner showing its progress and Cancel while the learner carries on. The APK must match its line in the release's `SHA256SUMS.txt`, then Android's package installer opens it through a FileProvider: at once, or after the lesson or review on screen, since installing restarts Kiyo. The first time, Android itself asks to allow installs from Kiyo. A learner who comes back without installing gets Install again on the same file. A download that breaks off or doesn't match is deleted and offers Try again and a link to the release page. The file is removed on the first start of the new version. The Play build turns all this off (a build flag).
- **Report a mistake:** opens the email app with the learner's note over the phrase id, its Sinhala and the app version. Release builds get the address from the `KIYO_REPORT_TO` secret; builds without it hide the action, so no address sits in the repo.
- **Permissions:** `INTERNET` (speech check, updates), `RECORD_AUDIO` (speech check), `POST_NOTIFICATIONS` and `RECEIVE_BOOT_COMPLETED` (the reminder, set again after a restart), `REQUEST_INSTALL_PACKAGES` (the in-app update, GitHub build only; the Play build will leave it out), and `VIBRATE`, which the notifications plugin adds. Nothing else.

## Lessons in the app (M4)

The contract the M4 parts build to; interfaces in `lib/core/` (content, progress, audio, reminder), in-memory fakes in `test/support/core_fakes.dart`.

- **Content:** `ContentRepository` reads the packed JSON (`AssetContentRepository`): the course index, a lesson, or a phrase by id through the lesson that teaches it.
- **Progress:** `ProgressStore` (drift): finished lessons, one FSRS card per taught phrase, and sessions by day. Finishing a lesson gives its phrases cards rated good, so their first review comes when FSRS says. A practice answer rates its phrase: right first try good, right after a miss hard, a miss again.
- **Daily goal and streak:** a session is a finished lesson or review. The goal ring is today's sessions over the daily goal (1 by default, set in Settings). The streak counts days in a row with a session, ending today, or yesterday while today has none yet.
- **Home:** the course path; lesson 1 is always open, each next lesson opens when the one before is done. When phrases are due, a review entry sits above the next lesson.
- **A lesson session:**
  1. the dialogue in its scene, line by line: the speaker talks with the clip in their voice, the bubble shows the four lines, any line can be replayed or slowed;
  2. the phrase cards, each with the four lines, play and slow, its tip and Report a mistake;
  3. practice, about 10 exercises: listen and pick the meaning (every phrase), build the sentence from word tiles (phrases of two or more words), listen and reply (a dialogue line, pick the next line from the other speaker); a missed exercise comes back once at the end;
  4. done: celebration, the streak, phrases learned.
- **A review session:** up to 20 due phrases, listen and pick or build the sentence, each answer rated.
- **Audio:** `ClipPlayer` plays one clip at a time (just_audio), normal or 0.75 speed; its position drives the speaker's mouth. `FeedbackPlayer` plays the right, wrong and done sounds with a light buzz.
- **Reminder:** `Reminder` schedules one inexact daily notification at the learner's time, asking for the notification permission first (Android 13 and later).
- **First open:** a short welcome from the cast, the teaching language, and the reminder time; then Home.
- **Report a mistake:** `MistakeReporter` (`lib/core/report/`), provided like the other dependencies; the action shows only when it is `enabled`.

## Letters and signs (M5)

The contract the M5 parts build to: the data in `content/`, what the tools pack, and the app's models in `lib/core/content/content.dart` and exercise kinds in `lib/features/lesson/exercises.dart`.

- **`content/letters.yaml`**: the Letters course, a list of sets in course order:

  ```yaml
  sets:
    - id: letters-1                  # unique among lessons and sets
      title: {ta: "...", en: "..."}
      after: hello                   # the lesson or set it follows on the course path
      letters: [අ, ආ, ක, ම, කා]      # what it teaches, in order; a vowel sign is written on ක
      words:                         # real sign words, made only of letters taught by now
        - id: letters-1.amma         # <set id>.<slug>
          si: ...
          ta: ...                    # its meaning in Tamil (a place name in its Tamil form)
          en: ...
          checked: [wiktionary, google-translate]
  ```

  Sets teach reading only. About ten of them: the vowels, the common consonants in groups of 4 to 6, the vowel signs, the vowel killer (al-lakuna) and the common joined letters, ordered so that sign words come early. Sign words are what boards say (written Sinhala, unlike the spoken phrases): town names, bus stop, entrance, exit, hospital, pharmacy, police, post office, bank, toilet and the like.
- **`content/signs.yaml`**: the boards Read the sign draws: `{id, kind, word, extra?}`, where `kind` is `bus`, `street`, `shop`, `office` or `notice`, `word` is a sign word's id, and `extra` is a second line some boards carry (a bus's route number). The shapes and colours of each kind are the app's (no photos).
- **Checks** add: ids unique across lessons and sets; `after` names an earlier lesson or set; every code point of a word's Sinhala (the joiner, spaces and punctuation aside) is among the letters taught by its set or an earlier one on the path; a sign's `word` exists; words are checked against sources like phrases.
- **Clips:** every sign word is voiced in the narrator's voice (`f2/<word id>`), heard back like phrases. Letters get no clips: the voices can't say a lone letter reliably, so a letter is taught by its Tamil letter, its English letters and the words it appears in.
- **Packed:**
  - `index.json` gains `"letters": [{id, title, letters: <count>, words: <count>}]` and `"path": [{"kind": "lesson" | "letters", "id": ...}]`, the course path in order: the lessons in order, each set placed right after its `after` item (sets after the same item in file order). Without `path`, the path is the lessons in order.
  - `letters/<id>.json`: `{id, title, letters: [{si, ta, en}], words: [phrase objects as in lessons]}`. A letter's `ta` and `en` are its helper lines from `letters.py`.
  - `signs.json`: `{"version": 1, "signs": [{id, kind, word, extra?}]}`.
- **App models:** `LetterItem`, `LetterSet`, `Sign`, `PathItem`; `Course.path` and `Course.letterSets`; `ContentRepository.letterSet(id)` and `signs()`, and `phrase(id)` also finds a set's words.
- **The course path:** Home draws the path's items in order, lessons and letter sets alike; each opens when the item before it is done (lesson 1 always open). A set's node shows its first letter instead of the play icon.
- **A letter set session** (route `/letters/:id`): one card per letter (the Sinhala letter large, its Tamil letter, its English letters, a word of the set that uses it when there is one), then practice: a `PickLetter` for every letter (pick the Tamil letter, or the English letters in English), a `ReadSign` for every word (its board, or a notice board for a word without one; pick what it says), a miss coming back once; then done. Finishing it marks the set done (`completeLesson` with the set's id) and gives its words review cards, rated like a lesson's phrases.
- **Read the sign elsewhere:** reviews ask a due sign word as a `ReadSign`. A lesson's practice asks only about its own phrases and dialogue (changed 2026-12-03: mixed-in sign words confused a learner replaying lesson 1).
- **Exercise kinds:** `PickLetter` (its `phrase` is the letter as a phrase: `si` the letter, meaning its Tamil and English letters, no clip) and `ReadSign` (`phrase` the sign word, `sign` its board or null, the word's clip said back after a right answer). Both pick one of four options.

## Speak and check (M6)

The learner says a phrase and the phone's speech recognizer checks it. It is practice only: a miss never counts against the phrase.

- **Where:** a lesson's practice adds up to two `SayPhrase` questions (`lessonSays`), on phrases of two or more words (a lesson without them asks none), each after its phrase's listen and pick. They are drawn after every other question, so the rest of the practice is the same with or without them. Reviews and letter sets don't ask them.
- **When:** only while Speaking practice is on in Settings (on by default) and the phone is online when the lesson starts: a DNS lookup made while the lesson loads. One that fails means offline; one slower than 2 seconds counts as online, since mobile data often answers late and a try reports a lost connection itself.
- **The question:** "Say this", the speaker with play and slow, the phrase in Sinhala over its helper letters, its meaning, and a microphone button. Until the microphone is allowed, one line under it says the voice goes to Google; the first tap then brings Android's microphone prompt. A tap while listening stops early; otherwise Google ends the try once the learner stops speaking, and Kiyo stops it after 10 seconds. While it listens, a ring around the button swells with the voice (`Motion.listen*`).
- **A try** (`SpeechTry` in `lib/core/speech/device_speech_check.dart`): no pause limit is set, as the plugin's pause counts from the last recognized words and Sinhala often has none until the end (a 3-second pause cut learners off, fixed in v0.7.1). Once listening is done, the final result is awaited for up to 3 seconds, since Google sends it over the network. Words recognized on the way count as guesses too, and are judged when a try ends without a final result (no match, done, an error). A try still winding down (the plugin counts one as listening for a moment after its answer) is cancelled before the next starts, which then waits 150 ms for it to let go of the recognizer, since Android 10 drops the recognizer just after a cancel.
- **Matching** (`lib/core/speech/said_right.dart`): the phrase and each of the recognizer's guesses (up to 10) are folded to the sounds a learner controls: anything outside the Sinhala block dropped (spaces, punctuation, digits, joiners), two-part vowel signs joined, the vowel killer dropped, long vowels made short, aspirated consonants plain, ණ and න, ළ and ල, ශ ෂ and ස each made one, the half-nasals plain. A guess at most 35% of the folded phrase's length away in edits (at least one edit) is right.
- **Answers:** right gives the verdict and a good rating. A miss shows "Try again" under the button, and under it what the recognizer heard; after three, a calm verdict with the phrase and no rating. Hearing nothing is not a try. A Say question is never asked again at the end.
- **Can't speak now** passes this and every later Say question of the session, unrated, and so does a lost connection or a recognizer that can't check Sinhala (each with a note). Only a refused microphone turns Speaking practice off, with a note that Settings turns it back on: a recognizer's faults often pass, and turning speaking off for them left learners without it.
- **Code:** `SpeechCheck` (`lib/core/speech/speech_check.dart`): `offered()` (the switch and the network), `allowed()` (the microphone, without asking), `listen()` giving a `Hearing` (`Heard` with the guesses, `HeardNothing`, `SpeechOffline`, `SpeechDenied`, `SpeechUnavailable`), `stop()`, `cancel()` and `turnOff()`. `DeviceSpeechCheck` runs the speech_to_text plugin in `si-LK` without Bluetooth; `FakeSpeechCheck` in `test/support/core_fakes.dart` plays scripted hearings.
- **Android:** `RECORD_AUDIO`, and a `<queries>` entry for `android.speech.RecognitionService`, without which Android 11 and later hide the recognizer from Kiyo.

## Showing Sinhala and Tamil (M0b)

Noto Sans Sinhala and Noto Sans Tamil are bundled (SIL Open Font License), with a Latin face picked in the look pass. Flutter shapes text with HarfBuzz, which handles Sinhala's joined letters. Golden tests render the hard cases (yansaya, rakaransaya, repaya, touching letters), so a Flutter upgrade can't break them unnoticed.

## Releases and CI

- `ci.yml`, on pull requests: one quick job that runs only what changed: the lesson checks and tool tests (Python), the clip lock check, and the app's format, analyze and tests. Golden frames run locally only (tagged golden; text and vectors render slightly differently on Linux), so CI skips them.
- `release.yml`, on a version tag: builds the signed APKs with the key from GitHub secrets and attaches them to a GitHub Release.
- Public repo rules: secrets only in GitHub secrets, no `pull_request_target`, nothing personal in files, commits or test data.
- Versions `x.y.z`, build number `x*1000000 + y*1000 + z`.

## Testing

- Tools (pytest): the lesson checks, the helper-letter golden list, the packer, the clip lock, the mouth tracks.
- App: unit tests (content loading, review scheduling across days, answer matching, helper-line rendering), widget tests (the lesson flow and each practice type), golden tests (Sinhala joined letters, key animation frames, screens in Tamil and large text).
- Motion: frame renders, contact sheets and preview clips for every animation (see Motion and art), plus frame timings in a profile build.
- Phones: the emulator or a family phone, always with your OK. The voices, the motion and Speak and check are tried on a real phone before the family test.
