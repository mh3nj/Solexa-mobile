# SOLEXA Mobile (Flutter + Dart)

[![License: PolyForm Noncommercial 1.0.0](https://img.shields.io/badge/License-PolyForm%20Noncommercial%201.0.0-blue.svg)](LICENSE)

Official Flutter application for Android and iOS implementing the complete SOLEXA mobile architecture, autonomous investigation workflows, source policy evaluator, extension permission sandbox, speech reader, standalone/desktop-paired modes, and Settings Theme Studio (SOLEXA Graphite + 34 `mh3nj-themes`).

## Highlights
- **Reactive Vector Branding**: `SolexaIcon`, `SolexaLogoHorizontal`, and `SolexaLogoVertical` dynamically render using the active theme's `accent` and `ink` tokens.
- **Settings & Theme Studio**: Built directly inside Settings (without desktop-only startup or tray preferences), supporting Add, Duplicate, Edit, Delete, Preview, Apply, Save, Save & Apply, and Solexa/VS Code JSON import.
- **Full Domain Engine**: Investigation creation, lifecycle monitoring (Pause/Resume/Stop/Complete), finding confidence classification (`Established`, `Probable`, `Disputed`, `Unverified`, `Unknown`), policy precedence preview, sensitive MCP permission confirmation, and speech playback controls.

## Run
```bash
flutter pub get
flutter test
flutter run
```

CI runs analysis and tests only. It does not build or upload APKs; Android release APKs are uploaded manually to the draft GitHub release.

## License

Licensed under the PolyForm Noncommercial License 1.0.0. See [LICENSE](LICENSE).
