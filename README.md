# Kiyo

Learn everyday Sinhala through Tamil, with English as a switch. Kiyo is for Tamil speakers who live or work among Sinhala speakers: short lessons built around real moments (the bus, the shop, the canteen, campus or work), and the Sinhala letters you need to read boards and signs.

Every phrase shows the Sinhala, the same words in Tamil letters and in English letters, and the meaning, and every phrase can be heard in a natural voice. Kiyo works offline, is free, and has no ads, accounts or tracking.

**Status:** in development. The plan is in [docs/PLAN.md](docs/PLAN.md) and the design in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Install

Android 8 or later. Download the APK for your phone from the latest [release](../../releases/latest): `arm64` for most phones, `arm` for older 32-bit ones. Kiyo tells you when a newer version is out.

## Build

```bash
cd app
flutter pub get
flutter run
```

Lesson tools and checks are described in [CLAUDE.md](CLAUDE.md) (Commands).

## Releases

Merging a `feat` or `fix` into `main` publishes a release (`.github/workflows/release.yml`). The workflow signs the APKs with the release key from these repository secrets: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` and `ANDROID_KEY_PASSWORD`. Without them it builds nothing.

## Licences and credits

- Code: [MIT](LICENSE).
- Lessons, voice clips and art: [CC BY-SA 4.0](LICENSE-CONTENT.md).
- Fonts: Noto Sans Sinhala and Noto Sans Tamil, [SIL Open Font License](app/assets/fonts/OFL.txt).
- Voices: made with the SinhalaVITS models by Dialog Axiata PLC and the Dialog-UoM Research Lab (MPL-2.0).
