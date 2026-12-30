<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/readme/banner-dark.gif">
    <img src="docs/readme/banner-light.gif" alt="Kiyo: everyday Sinhala, through Tamil. Two students greet each other in Sinhala at a campus gate" width="100%">
  </picture>
</p>

<p align="center">
  <a href="https://github.com/ThivaaVipul/kiyo/releases/latest"><b>Download for Android</b></a>
  &nbsp;|&nbsp; Android 8+ &nbsp;|&nbsp; Free, no ads, no accounts, no tracking
</p>

Kiyo teaches the Sinhala people speak, and the letters on boards and signs, to Tamil speakers who live or work among Sinhala speakers. Lessons are explained in Tamil, with English as a switch, and are built around real moments: the bus, the shop, the canteen, campus and work.

Every phrase shows the Sinhala, the same words in Tamil letters and in English letters, and the meaning, and every phrase can be heard.

## See it work

<table>
  <tr>
    <td align="center" valign="top" width="33%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/readme/talk-dark.gif">
        <img src="docs/readme/talk-light.gif" alt="A dialogue at the shop, line by line, with both characters talking" width="250">
      </picture>
      <br><b>Hear it</b><br>A short dialogue, line by line
    </td>
    <td align="center" valign="top" width="33%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/readme/practice-dark.gif">
        <img src="docs/readme/practice-light.gif" alt="Practice: picking a meaning, building a sentence, saying a phrase, then the celebration" width="250">
      </picture>
      <br><b>Practise it</b><br>Pick, build, then say it yourself
    </td>
    <td align="center" valign="top" width="33%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/readme/read-dark.gif">
        <img src="docs/readme/read-light.gif" alt="Learning Sinhala letters, then reading them on boards" width="250">
      </picture>
      <br><b>Read it</b><br>Learn the letters, then read the sign
    </td>
  </tr>
</table>

## Tamil first, English as a switch

<table>
  <tr>
    <td align="center" valign="top" width="33%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/readme/home-ta-dark.png">
        <img src="docs/readme/home-ta-light.png" alt="The course path, in Tamil" width="250">
      </picture>
      <br><b>The course path</b><br>in Tamil
    </td>
    <td align="center" valign="top" width="33%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/readme/card-ta-dark.png">
        <img src="docs/readme/card-ta-light.png" alt="A phrase card, in Tamil" width="250">
      </picture>
      <br><b>A phrase card</b><br>in Tamil
    </td>
    <td align="center" valign="top" width="33%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/readme/card-en-dark.png">
        <img src="docs/readme/card-en-light.png" alt="The same phrase card, in English" width="250">
      </picture>
      <br><b>The same card</b><br>in English
    </td>
  </tr>
</table>

## What's inside

- **15 lessons, 130 phrases** in four units: First words, Getting around, Shops and food, Study and work
- **Nine letter sets, 45 letters,** each ending with real words to read on boards and signs
- **Practice** that mixes listening, building sentences, replying, and reading signs
- **Speak and check:** say a phrase and the phone checks it
- **Daily reviews** that bring each phrase back just before you would forget it, with a goal, a streak and a reminder
- **Slow play** for any phrase, and a calm mode when your phone asks for less motion

Lessons, voices and reviews work offline. Only two things use the internet: Speak and check, where Google's speech recognition on your phone hears your voice (Kiyo says so before the first use, and you can turn it off), and the check for a new version.

## Install

1. Open the [latest release](https://github.com/ThivaaVipul/kiyo/releases/latest) on your phone.
2. Download the `arm64` APK. Older 32-bit phones need `arm`.
3. Open it and allow the install.

Kiyo tells you when a newer version is out and can install it for you.

**Status:** v0.9.0, in testing with a small group. More lessons are being written, 20 in all, and Google Play comes later. The plan is in [docs/PLAN.md](docs/PLAN.md).

## Build it yourself

You need Flutter 3.44 (stable) and the Android SDK.

```bash
git clone https://github.com/ThivaaVipul/kiyo.git
cd kiyo/app
flutter pub get
flutter test
flutter run
```

```text
app/       the Flutter app
content/   the lessons, letters and signs, as text files
tools/     Python tools that check, voice and pack the lessons
scripts/   release and CI helpers
docs/      plan, architecture, writing guide and the images above
```

Lessons are data: the tools turn `content/` into what the app shows and plays. How that works is in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md), how to write a lesson in [docs/CONTENT.md](docs/CONTENT.md), and the commands in [CLAUDE.md](CLAUDE.md).

## Releases

Merging a `feat` or `fix` that changes the app into `main` publishes a release ([release.yml](.github/workflows/release.yml)). It uses these repository secrets:

| Secret | What it is for |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` | Signing the APKs. Without them nothing is built. |
| `KIYO_REPORT_TO` | Where Report a mistake writes. Without it the app hides that action. |

## Licences and credits

- Code: [MIT](LICENSE).
- Lessons, voice clips and art: [CC BY-SA 4.0](LICENSE-CONTENT.md).
- Fonts: Noto Sans Sinhala, Noto Sans Tamil and Nunito, [SIL Open Font License](app/assets/fonts/OFL.txt).
- Voices: made with the SinhalaVITS models by Dialog Axiata PLC and the Dialog-UoM Research Lab (MPL-2.0).
- The images above are the app's own screens and art, rendered from its code.
