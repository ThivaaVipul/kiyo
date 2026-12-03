# Kiyo plan

Living document, updated as work proceeds. Last updated: 2026-12-01.
Status: **M5 done on branch feat/m5-letters-signs (2026-12-03); M6 Speak and check next.** v0.4.3 is the latest release; in-app updates are verified on a phone.

Kiyo teaches everyday spoken Sinhala, and reading Sinhala on boards and signs, to Tamil speakers who live or work among Sinhala speakers. Lessons are explained in Tamil, with English as a switch. Every phrase shows the Sinhala, the same words in Tamil letters and in English letters, and the meaning, and every phrase can be heard in a natural voice. It feels like a game: playful motion, vector art and a small cast of characters who talk. It works offline, is free, and has no ads and no accounts. Family and friends use it first; Google Play, under ShipKnot, comes later. The name comes from the Sinhala *kiya*, "say".

## Decisions (2026-12-01, grilling session)

- **Learners:** Tamil speakers who moved, for study or work, to a place where Sinhala is spoken: students, workers, officers. They read Tamil and most read some English. Lessons are explained in Tamil first; English is a switch.
- **Goal:** within the first month or so, handle everyday moments in Sinhala (the bus, the shop, the canteen, directions, campus or work) and read the Sinhala on boards and signs. Kiyo teaches the Sinhala people speak, not the formal written language. No writing goal.
- **Release:** family and friends first, installing from GitHub Releases. Google Play under ShipKnot later, free and without ads. Voices, word sources and licences are chosen so the Play release needs no rework.
- **Every phrase, four lines and sound:** the Sinhala; the same words in Tamil letters; in English letters; the meaning in Tamil (or English). Tamil letters can't show some Sinhala sounds (b, d, g, and the "ae" in "cat"), so those letters carry a small mark, and the audio has the final word. The helper lines are generated from the Sinhala by rule, never typed by hand.
- **Writing the lessons:** Claude drafts every lesson (Sinhala, Tamil and English) and cross-checks each phrase against dictionaries, translators and open word lists. No native-speaker review (your call); Risks covers how mistakes are kept down.
- **Audio:** ready-made clips inside the app, voiced once on the PC by the most natural free voice. Claude picks the voice with listening tools (earshot) plus a round-trip check: each clip is transcribed back and must match the Sinhala it should say. No live phone voice: the phones' built-in Sinhala voice sounds flat.
- **Lessons:** built around real situations. Each lesson: a short dialogue, 6 to 10 new phrases, practice, then quick reviews on later days (spaced repetition). Grammar comes as small tips, only when a phrase needs one.
- **Practice:** every lesson has listen and pick the meaning, build the sentence from tiles, and the daily reviews. The first version also has:
  - **Read the sign:** Sinhala boards drawn in the app (bus boards, shop names, street and office signs); read it, pick what it says.
  - **Listen and reply:** hear a line from the dialogue (a shopkeeper, a conductor, a classmate), pick the right reply.
  - **Speak and check:** say the phrase; Google's speech recognition on the phone checks it, leniently. Online only.
  - Letter tracing is left for later.
- **Name:** Kiyo, package `app.kiyo` (free on Play on 2026-12-01). Another app on Play is called KIYO, so the store title says what Kiyo is, for example "Kiyo: Learn Sinhala in Tamil".
- **Motion and art (added right after the grill):** playful, game-like animation and vector art throughout, done properly: bouncy buttons and answer feedback, celebrations, a course path to walk, and a small cast of characters who act out and speak the dialogues. Kiyo's own style and characters, nothing copied from other apps. A dedicated Claude agent builds this work and verifies it from rendered frames before it lands.

### Defaults (accepted 2026-12-01, change any of them)

1. **Letters:** a Letters course beside the lessons. Sinhala letters come in small sets (vowels, common consonants, vowel signs, the common joined letters), and each set unlocks real sign words that use them, which then appear in Read the sign. Reading only.
2. **Progress:** stays on the phone. No sign-in, no server. Android's own backup carries it to a new phone.
3. **Daily rhythm:** a small daily goal, a streak, and one reminder at a time the learner picks. No points races or leagues.
4. **First family build:** about 20 situation lessons (around 300 phrases) plus the Letters course. More lessons arrive in updates.
5. **Tamil:** everyday Sri Lankan Tamil for meanings, tips and app text.
6. **Mistakes:** every phrase has "Report a mistake", which opens an email with the phrase id and the app version.
7. **Updates:** lessons ship inside the app, so fixes come with app updates. The family build checks GitHub Releases once a day and offers new versions; the Play build leaves updates to Play.
8. **Repo:** public, under your personal GitHub account (changed from the shipknot organisation on 2026-12-01, your call), so releases download without an account and CI minutes stay free. Nothing personal goes in it. Play publishing stays with ShipKnot.
9. **Privacy:** no ads, analytics or tracking. Only Speak and check sends the learner's voice to Google's speech service, and the app says so before the first use.
10. **Look:** 2 or 3 art directions (colours, type, characters, motion) rendered as images and short silent clips from real widgets; you pick one. Light and dark. Every screen is checked in Tamil and with large text.
11. **Stack:** Flutter, Android only (Android 8 and later), Cubits, a local database (drift) for progress, FSRS for scheduling reviews, Noto Sans Sinhala and Noto Sans Tamil bundled.
12. **Lesson pipeline:** lessons are text files in the repo. Tools check them, generate the helper lines, voice the clips, check every clip and pack everything into the app.
13. **Order:** risk checks first (M0), then setup, the pipeline with the first lessons, the look with characters and motion, the lesson player, Letters with Read the sign, Speak and check, and a family test. Play comes after.

### Proposed in the plan (for your review)

14. **Two voices:** a woman's and a man's, so a dialogue (customer and shopkeeper, two classmates) sounds like two people. Each character keeps one voice.
15. **Slow button:** every clip also plays at 75% speed, pitch kept.
16. **Talking characters:** in a dialogue the speaking character's mouth moves with its clip, driven by the clip's loudness, worked out when the clip is made.
17. **Feedback sounds and haptics:** short sounds for right, wrong and lesson done, picked and checked with earshot, plus a light buzz. Both can be switched off, and reduced-motion settings get a calm, static version of every animation.
18. **32-bit phones too:** release APKs for 64-bit and 32-bit ARM phones, since many cheaper phones still run 32-bit Android (checked in M1).
19. **Licence:** MIT for the code; lessons, clips and art under CC BY-SA 4.0 (others may reuse them with credit, under the same terms). The alternative is keeping lessons and art all rights reserved. Settled in M1.
20. **Claude tooling:** earshot for voices and sounds; the Flutter, Flutter animations and drift skills; the UI and UX skill and the frontend design skill for the look; current library docs through context7 and the Dart tools; a graphics and motion agent for every animation and illustration, each verified from rendered frames, then reviewed before merge.

## How a learner's first two weeks go

- **Day 1:** first open: Tamil or English, a short animated welcome from the cast, the reminder time. Lesson 1, "Hello, thanks and sorry": two characters act out the dialogue (tap any line to hear it again, or slower), 8 new phrases, about 10 quick exercises with bouncy feedback. Five minutes, a celebration, and the streak starts.
- **Day 2, on the bus:** the reminder. Yesterday's phrases come back as reviews first, then lesson 2. Letters set 1 (the first vowels) opens on the course path.
- **Day 5:** "At the shop": Listen and reply with the shopkeeper; with mobile data on, Speak and check.
- **Week 2:** at a bus stop, the learner reads the town name on a board: the Letters course taught those letters and Read the sign practised that board. Reviews keep earlier phrases fresh, shorter each day as they stick.

## What a lesson looks like

1. **Dialogue:** a short animated scene of 4 to 8 lines; the two characters speak in their own voices, each line with its four lines of text.
2. **New phrases:** 6 to 10 cards from the dialogue, each with sound and, where useful, a one-line tip.
3. **Practice:** about 10 quick exercises mixing listen and pick, build the sentence, listen and reply, read the sign (once its letters are known) and speak and check (when online). Right answers pop, wrong ones shake, and the progress bar fills as you go.
4. **Done:** a celebration, the streak, what was learned, and when the reviews come back.

A phrase card ("Give me a tea, please"):

```
මට තේ එකක් දෙන්න              Sinhala
மட தே எகக் தெ³ன்ன              Tamil letters (the mark on தெ³ says "de", not "the")
mata thē ekak denna           English letters (the line on ē means a long e)
எனக்கு ஒரு தேநீர் தாருங்கள்     meaning
```

## Course outline (first family build)

Titles in English here; the app shows them in Tamil or English.

1. **First words:** (1) Hello, thanks and sorry; (2) About me: name, where from, "I don't speak Sinhala well", "say it slowly"; (3) Numbers 1 to 10 (11 to 20 in a later lesson, since a lesson teaches at most 10 phrases); (4) Money and prices: how much, rupee amounts up to a thousand, too expensive, a lower price.
2. **Getting around:** (5) Which bus? Where it goes, when it leaves; (6) On the bus: ticket, fare, "stop here"; (7) Asking the way: left, right, near, far; (8) Three-wheeler: where to, how much, stop here.
3. **Shops and food:** (9) At the shop: do you have, how much, give me; (10) At the canteen: rice and curry, tea, the bill; (11) At the market: fruit, vegetables, half a kilo.
4. **Study and work:** (12) First day: the office, the lecture hall, the toilet; (13) Classmates and colleagues: small talk; (14) Time and days: what time, today, tomorrow, late; (15) On the phone: who's speaking, call me later, I'm coming.
5. **Living there:** (16) Room and boarding: rent, water, power, key; (17) Feeling ill: pharmacy, doctor, it hurts; (18) Help: police, lost, emergency numbers; (19) At the counter: forms, ID, bank, post office; (20) Friendly talk: weather, food, festivals, see you.

**Letters course:** about 10 sets: the vowels, the common consonants in groups of 4 to 6, the vowel signs, and the common joined letters. Each set ends with real sign words: town names on bus boards, bus stop, entrance and exit, hospital, pharmacy, police, post office, bank, toilet.

## What we know (research, 2026-12-01)

- **The gap:** no major course app teaches Sinhala, and the few apps that teach it through Tamil are iPhone-only or unmaintained. Most teach through English.
- **Spoken and written Sinhala differ a lot** (verb endings, pronouns, some words). Dictionaries and translators lean written, so each phrase is written in its spoken form and checked as such.
- **Phone voices:** Google's text-to-speech has a Sinhala voice, but it sounds flat; Samsung's own engine has no Sinhala.
- **Natural voices that are free to use:** Gemini's text-to-speech models list Sinhala (still Preview); SinhalaVITS (open source, December 2025, from Dialog Axiata and the University of Moratuwa) has a female and a male Sri Lankan voice; an open Piper voice exists at medium quality. Ruled out: Microsoft's Sinhala voices (they need an Azure account with a card, and the free side door is unofficial) and Meta's MMS voices (non-commercial only).
- **Speech recognition:** Google's recognizer handles Sinhala online only. No good free offline option (Vosk has no Sinhala; Whisper is weak in Sinhala and heavy on a phone).
- **Showing Sinhala:** Flutter shapes text with HarfBuzz, which handles Sinhala's joined letters, and no rendering bugs are open. Bundle the font and test the joined letters.
- **Camera reading:** Google's on-device text recognition has no Sinhala, so there is no camera mode (not wanted anyway).
- **Handwriting:** Google's on-device handwriting recognition supports Sinhala, so letter tracing stays possible later.
- **Open word data:** Wiktionary (CC BY-SA), Wikidata lexemes (CC0) and the FLORES-200 sentences (CC BY-SA) can be checked against. The government's trilingual dictionary has no open licence, so nothing is copied from it.
- **Animation tools:** visual-editor formats (Rive, Lottie) need a design app to author. Vector art written as SVG plus Flutter's own animation can be written, rendered frame by frame and tested by an agent, so Kiyo uses those.
- **Who else needs this:** public officers must reach a set level in the second official language, with 200, 150 and 100-hour courses and an oral test: a likely audience once Kiyo is on Play.

## Milestones

- [x] **M0 Risk checks** (throwaway work outside the repo; installs and any key only with your OK). **Done 2026-12-01:** all four passed.
  - [x] **M0a Voices:** the same 20 everyday phrases and dialogue lines voiced by each candidate: Gemini text-to-speech (needs a free AI Studio key), SinhalaVITS female and male, the open Piper voice, and the phone's Google voice as the baseline. Claude ranks them with earshot (natural or robotic, clarity, noise) and the round-trip check, then picks the two voices. If none sounds natural enough, a person records the core phrases instead. **Done 2026-12-01** (24 phrases, 5 voices; Gemini skipped for now, no key; the phone voice was already ruled out as flat). **Picked: SinhalaVITS F2 "Sanuki" (woman) and M2 "Roshan" (man)**, both professionally recorded for Dialog Axiata and the University of Moratuwa, MPL-2.0:

    | Voice | Round-trip CER | AudioSet "Speech synthesizer" | Reads real (earshot) | Noise floor |
    | --- | --- | --- | --- | --- |
    | SinhalaVITS F2 (picked) | 0.107 | 0.013 | 10/24 | -89 dBFS |
    | SinhalaVITS M2 (picked) | 0.116 | 0.067 | 20/24 | -90 dBFS |
    | Piper "Dilu" | 0.095 | 0.000 | 19/24 | -47 dBFS (hiss) |
    | SinhalaVITS M1 | 0.146 | 0.097 | 17/24 | -87 dBFS |
    | SinhalaVITS F1 | 0.189 | 0.015 | 15/24 | -90 dBFS |

    Why: M2 beats M1 on every signal. F2 is a close second on the round trip but clean, consistent and from the same production as M2, so dialogues sound like one cast; Dilu carries a hiss floor, uneven loudness and an unstated training source (a Play risk). Honest limit: in earshot's forced choice every clip of every voice reads as "a robotic synthesized computer voice", so no voice is proven to sound native; a real listener should hear a few clips before the family test. Gemini text-to-speech can still be tried with the same scripts if a key is added, and would replace these if it wins. Known slips to handle in writing: the f in ෆාමසිය came out as h or s on several voices.
  - [x] **M0b Showing Sinhala:** the hard joined letters rendered in Flutter with Noto Sans Sinhala, compared with a browser's rendering. **Passed 2026-12-01:** Flutter and the browser shape every case the same (sri, rakaransaya, yansaya, repaya, touching letters, ksha, the special u forms, half-nasals, all vowel signs), and the Tamil marks and English macrons render through the bundled fallback font.
  - [x] **M0c Helper letters:** the rules from Sinhala to Tamil letters and to English letters, including the marks. **Passed 2026-12-01:** a table-driven converter (the letter tables are data, the code plain ASCII) passes 124 golden rows: every letter and vowel sign, the joined letters, half-nasals, words and whole phrases. The golden list grows to about 300 in M2. Rules settled:
    - **English letters:** long vowels carry a line (ā ī ū ē ō), "ae" sounds are æ and ǣ; dental t is "th" and retroflex t is "t" (the everyday Sri Lankan way); ව is "w". A doubled "ee" was ruled out because Tamil readers take it as ஈ.
    - **Tamil letters:** க ச ட த ப always mean the hard sound; a small ³ after the syllable means the voiced one (தெ³ is "de"); a small ᵃ marks the "ae" vowels (கேᵃம is "kǣma"). Aspirated letters are written plain, since spoken Sinhala doesn't aspirate them; ශ and ෂ are ஷ, ස is ஸ, ජ is ஜ, ං is ங்; න is ந at the start of a word and before த, otherwise ன. The app explains the two marks once, in one line.
  - [x] **M0d Motion:** one sample character in vector parts that idles, blinks, talks in sync with a clip and cheers, rendered to frames and a short clip, and timed on the emulator for smoothness. Proves the art and motion approach before the look pass. **Passed 2026-12-01**, built by the graphics and motion agent and reviewed by Claude: a student in 14 SVG parts (precompiled with vector_graphics), idle, talk (on a real clip's mouth track), cheer with confetti, happy, sad and a reduced-motion pose; 44 tests including 10 golden key frames, a check that the art uses no layers, masks, blurs or clips, and at most 34 path draws a frame. Profile build on the emulator (host GPU): building a frame takes about 0.5 ms; rasterising takes about 16 ms, exactly what a bare spinning box takes on the same emulator, so the character adds next to nothing. Two single first-play hitches (about 100 ms) need a warm-up check on a real phone. To carry into M3: a rounded "oo" mouth, the mouth's timing tuned on a phone, idle redrawing only the parts that move, and goldens made on Linux for CI.
- [ ] **M1 Setup:** the public repo (with your OK), the Flutter app in `app/` (`app.kiyo`, Tamil and English), CLAUDE.md, README, slim CI on pull requests, the signing key (kept outside the repo, with a backup), signed release APKs on GitHub Releases, the update check, the bundled fonts, the licence. **Built locally 2026-12-01:**
  - [x] The app: Tamil first with an English switch in Settings, a stand-in Home, the update check (once a day, quietly; on demand in Settings; the APK for this phone's processor opens in the browser, so no install permission), Noto Sans Sinhala and Tamil bundled. Analyzer clean, 22 tests (update parsing, the update check's rules, language, Home and Settings in Tamil and English, large text).
  - [x] Lesson tools (`tools/`): the helper-letter converter from M0c as a library, 124 golden rows; release tooling (`scripts/release/`) for versions from Conventional Commits. 143 Python tests, ruff clean. A plain-ASCII guard for code (`scripts/check_ascii.py`).
  - [x] CI on pull requests (title, ASCII, app, tools) and the release workflow: on main, a `feat` or `fix` builds signed 64-bit and 32-bit APKs, checks both carry the release certificate, and publishes them with checksums. Both APK flavours built locally (15.3 MB and 17.8 MB, each with only its own processor's libraries).
  - [x] The release signing key in Documents\kiyo-signing (with a zip backup), its certificate pinned in the release workflow. Licences: MIT for code, CC BY-SA 4.0 for lessons, clips and art.
  - [ ] Git: the first commit (with your OK), then you publish the repo from GitHub Desktop and add the four signing secrets (Documents\kiyo-signing\README.txt). A first run on a phone or the emulator (the emulator needs about 7.4 GB free disk; a restart shrinks the page file).
- [x] **M2 Lesson pipeline and the first lessons:** the lesson format and its checks, the helper-letter generator, voicing with the chosen voices plus the round-trip check and the mouth tracks, the packer, and a writing guide (`docs/CONTENT.md`: spoken forms, the safe way to say "you" and to address people, polite requests). Lessons 1 to 4 written and voiced. Built 2026-12-01 by three agents in parallel (pipeline, voice, content), reviewed and committed feature by feature on `feat/m2-lessons`:
  - [x] Format and contract (`docs/ARCHITECTURE.md`), the lesson loader and clip lock, the checks, the packer, and CI running both. 303 Python tests.
  - [x] The writing guide (`docs/CONTENT.md`), the cast (Kavya the learner and narrator, Nuwan, Sunil), the sources, and lessons 1 to 4 (37 phrases, 31 dialogue lines). Every phrase checked against two to four sources: spoken forms chosen by counts in open parallel subtitles, meanings by back-translation, the Wikivoyage phrasebook, Wiktionary and Madura. Lower confidence, to watch in the family test: "my hometown is Kandy" (said with gama, "village", which is natural but literal), "say it a bit slowly" (hemin can also mean softly), "it's too expensive" (ganan wadiyi).
  - [x] The voice tooling: the models' Sinhala-to-Roman front end, trimming, loudness (-16 LUFS with a 5 ms peak limiter), Opus encoding, mouth tracks with a syllable pulse (longest wide-open run 4 frames, down from 11), model setup outside the repo (sha256, pickle scan, generator weights only: 139 MB a voice instead of 1 GB), and voicing with the round-trip check. A trial with the woman's voice gave -16.1 to -16.4 LUFS and clips of 4 to 10 KB.
  - [x] Voiced, packed and bundled 2026-12-01 (at low CPU priority, beside other work): 50 clips, -16.1 to -16.3 LUFS, peaks at most -2.1 dBTP, 324 KB in all; lessons packed to 36 KB of JSON and declared in the app. The round trip flagged 12 clips: 2 are the recognizer writing "kamak naha" as the contracted "kamak nae", and 10 are single number words, where the recognizer invents words for half-second clips (it "heard" three words in a 473 ms "eka"); their lengths (459 to 867 ms) and mouth tracks fit single words. So a person listens to the numbers lesson in the family test, and single words get a better check later (inside a carrier phrase).
- [x] **M3 Look, characters and motion.** 2026-12-01: three look agents rendered directions A "Bright and bouncy", B "Warm paper" and C "Sunset coast" from real widgets with real lesson data (comparison and motion clips in Desktop\kiyo-look); **you picked A**: cream and white surfaces, buttons on a darker ledge that sinks and springs back, teal for progress and actions, coral for the current lesson, mango for rewards, ink #1B2E35, Nunito with the Noto fonts. The M0 motion engine was ported into the app first (style-independent); then four agents build A in parallel: the cast, the scenes, the theme with the UI kit and motion set, and the sounds, vibration and icon. Originally planned as: 2 or 3 art directions rendered as images and short silent clips, you pick one; then the cast, the scenes for the 20 situations, the motion set (press, right, wrong, progress, celebration, streak, unlock, idle, talk, react), the course path, the feedback sounds, and the app icon. Each piece verified from its rendered frames and reviewed before merge.
  - **Done 2026-12-01** on branch feat/m3-look: the motion engine (from M0); the cast, Kavya, Nuwan and Sunil (14 SVG parts each, at most 31 path draws a frame); six scenes (campus gate, classroom, shop, bus stop, street, canteen) with the cast standing between their layers; the theme (light and dark, Nunito with the Noto fonts); the UI kit and motion set (ledge buttons, answer choices, feedback panel, progress bar with a shine, streak flame, course path, confetti, whole-word text for Tamil); four feedback sounds (tap, right, wrong, lesson done, about -22 LUFS so they sit under the voices) with a light buzz and switches in Settings; and the launcher icon (adaptive, with a themed layer). 207 app tests; goldens run locally only.
  - For M4: create FeedbackPlayer in app.dart; place characters with SceneView and SceneStage; the widget APIs are in lib/ui. On this PC the SVG compiler can drop a file when many compile at once under memory pressure (tests then say an asset is missing): touch that SVG and run again.
- [x] **M4 Lessons and practice.** 2026-12-02: four agents built it in parallel (core, player, practice, home) on a contract committed first (ARCHITECTURE, Lessons in the app). Home shows the course path with the streak, the daily goal ring and a review card when phrases are due. A lesson plays its dialogue in its scene, the speakers talking in time with their clips, then the phrase cards (four lines, play and slow, the tip, Report a mistake), about ten practice exercises (listen and pick, build the sentence, pick the reply; a miss comes back once) and the done screen. FSRS schedules every taught phrase in a drift database, and a review session takes up to 20 due phrases. The first open welcomes the learner and sets the language and an optional daily reminder (an inexact local notification); Settings adds the daily goal and the reminder. Report a mistake emails the address in the `KIYO_REPORT_TO` secret; builds without it hide the action. 349 app tests, all passing.
  - Follow-ups: answers during a lesson are only logged, so every taught phrase starts its reviews as good, and a phrase missed in the lesson waits as long as the rest. Pick the reply uses only question and answer pairs from the dialogues; lessons could name their reply questions and wrong options as data. A built sentence is not said back after a right answer. The "ae" mark (U+1D43) has no glyph in the bundled fonts and is drawn as Nunito's raised a (U+00AA); letters.py could emit that directly. The course index has no unit titles, so the app maps unit ids to its own words. The cast has no wave pose.
- [x] **v0.4.0, from the first phone test (2026-12-02):** the voices cut the last syllable of phrases without final punctuation ("samawenna" heard as "samawen") and changed tone from clip to clip. Fixed in the voicing: statements are voiced with a full stop, the voices run calmer (noise 0.3, duration noise 0.2, from the models' 0.667 and 1.0), the best of six takes with its ending heard is kept, and the voicing settings are part of each clip's fingerprint. Each take is tried with a full stop, a comma or nothing at the end, heard alone and after a short carrier sentence, and the one heard right, ending included, nearest the voice's usual pitch is kept. Result: the recognizer hears 40 of the 50 clips exactly (18 in v0.3.0), and the woman's voice is steadier from clip to clip (the spread of pitch across clips fell from 2.73 to 1.61 semitones). Still weak, to be recorded by a person (or a better voice): the woman's "රුපියල් දාහයි" (heard as "දහයි", ten) and "ටිකක් අඩු කරන්න" (heard as "එකක්"), and the single numbers එක, අට, හය (woman) and හත (man); the voices say single words less clearly than sentences. A Back button in the dialogue and phrase cards. The in-app update (grilled 2026-12-02): it downloads only when you tap Update, shows progress in the banner while you keep learning (with Cancel), checks the APK against the release's SHA256SUMS, offers Retry plus a link to the release page when it fails, opens Android's installer (Android asks once to allow installs from Kiyo), removes the downloaded file after updating, and shows no release notes. You install v0.4.0 by hand once; a small v0.4.1 right after checks the in-app update on your phone. Released as v0.4.0 to v0.4.3: v0.4.1 says a built sentence back; v0.4.2 fixed the installer hand-off (the FileProvider names its folder in the manifest, and a test reads the manifest so it cannot go missing again); v0.4.3 brings phrases missed in a lesson back sooner. The in-app update was verified on a phone from v0.4.2 to v0.4.3.
- [x] **M5 Letters and Read the sign.** 2026-12-03: nine letter sets (45 letters: common vowels and consonants, the vowel signs on ka, the vowel killer, the prenasalised and the common joined letters), each ending with the real words its letters already spell: 32 sign words such as town names, hospital, bank, post office and bus stop, each checked in two sources. 20 boards are drawn in the app (bus fronts with route numbers, street plates, office boards, shop signs, notices). The sets sit on the course path between the lessons; a set plays like a lesson (a card per letter with its Tamil letter beside it, then picking letters and reading its words on their boards, then done), and its words join the reviews; lessons and reviews ask Read the sign too. Sign words are voiced by the narrator with the same checks as phrases. 490 app tests and 382 tool tests, all passing.
  - Follow-ups for a native check: the entrance spelling (ඇතුල්වීම or ඇතුළුවීම), exit against departure, bus stop joined or spaced, College for විද්‍යාලය, the Tamil forms of a few place names, police as පොලිසිය. Sign words the recognizer heard differently, for a native listen: ගාල්ල and කෝවිල (a long vowel heard short), දඹුල්ල (the half-nasal heard plain), කුරුණෑගල (ga heard as ka), කිලිනොච්චිය and ආපනශාලාව. Letters that read alike in the helper lines (ථ and ත; in English න/ණ, ල/ළ, ද/ඩ) are never offered together. Left out for now: pharmacy (needs ෆ), STOP (English only on Sri Lankan signs), danger.
- [ ] **M6 Speak and check:** Sinhala speech recognition with lenient matching, the one-time notice about Google, hidden when offline.
- [ ] **M7 Family test:** all 20 lessons in, a release for family and friends, two weeks of real use, then fixes.
- [ ] **Later, Google Play:** the store listing as ShipKnot, a privacy page, the closed test (12 testers for 14 days), then production. The Play build leaves out the install permission (REQUEST_INSTALL_PACKAGES) through a build variant, since Play updates the app itself.

Parked ideas: letter tracing, more units, a phrasebook search, offline speech checking if a good free model appears.

## What needs your OK

- **M0:** installing the voice tools and models on this PC (a few hundred MB, removed afterwards; free disk space checked first), a free AI Studio key for the Gemini voice (optional: without it, Gemini is skipped), and starting the emulator for the motion timing.
- **M1:** the public repo under your account (you publish it from GitHub Desktop), the signing key's secrets in the repo settings, and every commit and push. Git setup and the co-author line approved 2026-12-01.
- **M3:** picking the art direction.
- **M7:** installing on family phones.

## Risks

- **Wrong or stiff Sinhala**, with no native reviewer. Kept down by: common everyday phrases only, written in spoken form; each cross-checked against at least two sources; the round-trip audio check (the voice and a recognizer must agree on the words); short tips instead of grammar lessons; and Report a mistake on every phrase. A native check can still be added if mistakes show up.
- **Voice quality:** if no free voice sounds natural enough in M0a, a person records the core phrases (a few hours for 300 phrases).
- **AI voices can misread:** a voice model may skip or change a word. Every clip is transcribed back and compared, and failures are voiced again or flagged.
- **Helper letters are approximate:** Tamil letters can't show every Sinhala sound, and English letters lose some vowel lengths and t/th differences. The marks help; the audio decides.
- **Speech check accuracy:** a learner's accent and Google's recognizer may disagree, so matching is lenient and a miss never blocks progress.
- **Animation cost:** rich motion can stutter on cheap phones. Every animation has a frame budget, characters and particles are isolated so they redraw alone, and timing is checked on a slow emulator profile and a real phone.
- **Art workload:** 20 scenes plus a cast is a lot of drawing. The style is flat and geometric so pieces share parts (bodies, faces, props), and scenes are built from a kit rather than drawn one by one.
- **App size:** about 300 phrases plus dialogue lines in two voices, compressed, plus vector art, should stay well under 20 MB.
- **Licences:** voices, sounds and word sources must allow a free public app. Open data is used for checking, not copied in bulk (Wiktionary and FLORES are share-alike).

## Facts and choices still open

- Whether Gemini's voices beat the picked SinhalaVITS pair (needs a free AI Studio key); the clip format (Opus or AAC, M2).
- The family test phones (make, model, Android version), kept out of the repo.

## Log

- 2026-12-03: M5 done. A contract committed first (data formats, models, exercise kinds and stand-in widgets) let four agents build the content, the tools, the app logic and the boards in parallel; the last part was finished without agents. The PC ran low on memory and disk (the Windows pagefile grew to 24 GB), so the voicing of the sign words was split over two runs and the local APK build was left to the release workflow.
- 2026-12-02: M4 done. Four agents built it in parallel; each part was reviewed and committed as it landed, with the word files' in-between states rebuilt so every commit compiles on its own. Report a mistake writes to the `KIYO_REPORT_TO` secret, which you added; the address never goes in a file. flutter_local_notifications needs library desugaring, and drift_dev 2.34 needs a cli_util override under Flutter 3.44. Pick the reply was narrowed to question and answer pairs after a render showed a natural reply ("It's okay" after "Thank you") marked wrong.
- 2026-12-01: M0d done and M0 complete. The emulator run needs `flutter drive --profile --no-dds`; frame timings come from `watchPerformance`, compared against a bare spinner on the same emulator. The emulator took the disk to about 1 GB free while running (its data plus a page file grown to 29 GB), so the M0 voice tools were removed afterwards and get reinstalled in M2.
- 2026-12-01: M0a done: five voices scored on 24 phrases with earshot and a round trip through a Sinhala Whisper model; SinhalaVITS F2 and M2 picked (table in M0a). Setup notes for M2: Coqui TTS 0.28 on Python 3.14 needs torch 2.11 with torchaudio 2.11.1, torchcodec and six; every checkpoint is scanned for unsafe pickle content and loaded weights-only; the models' own Sinhala-to-Roman front end is used as is.
- 2026-12-01: Plan approved; M0 started. M0b passed (Flutter shapes Sinhala exactly like the browser). M0c passed (124 golden rows; letter rules above). Mouth tracks prototyped from real clips: the voice models leave about half a second of silence at each end, so trimming belongs in the voicing step, and long vowels hold the mouth wide open, so the mapping gets a syllable pulse in M2.
- 2026-12-01: Idea brought and grilled: Sinhala for Tamil speakers, spoken first, with sign reading, voiced clips and four lines per phrase. Named Kiyo. Right after the grill: playful game-like motion and vector art, built and verified by a dedicated agent. Plan written.
