# Khatty

A prototype app for children with dysgraphia to practice handwriting and for parents to follow their progress.


## Screenshots

| Home | Writing Adventure | Letter Practice | Parent Results |
| :---: | :---: | :---: | :---: |
| ![Home](docs/screenshots/games-hub.png) | ![Writing Adventure](docs/screenshots/writing-adventure.png) | ![Letter Practice](docs/screenshots/letter-practice.gif) | ![Parent Results](docs/screenshots/parent-results.png) |

## What it does

- **Guided writing** — step-by-step watch, trace, and copy practice for letters and words
- **Personalized exercises** — recommends what to practice next based on recent weak areas
- **Targeted games** — River Bridge (steady strokes), Star Constellation (spatial accuracy), Listen & Pop (sound-to-letter), Qalloum's Maze (pencil control), and Pinch It (finger dexterity)
- **Parent view** — handwriting screening indicators across motor domains, practice analytics, AI screening, and reports for teachers or therapists

## Download

APKs are available from CI [Build APK](https://github.com/Abdelhadi-Wael/Khatty/actions/workflows/build.yml) workflow run.

## Build & run

```bash
flutter pub get
flutter run
```

```bash
flutter build apk --release --split-per-abi
flutter build linux --release
```

## Docs

- [Stroke format](docs/stroke-format.md)
- [Scoring](docs/scoring.md)
- [Pinch It](docs/finger-game.md)
- [CI and builds](docs/ci.md)
- [Backend API](backend/README.md)
- [Screening model](ml/dysgraphia/README.md)
