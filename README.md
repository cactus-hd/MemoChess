# ChessMemo

ChessMemo is a Flutter chess companion for reviewing PGN games with on-device
Stockfish analysis, coach commentary, and puzzle training.

## Requirements

- Flutter 3.41 or newer (Dart 3.11 or newer)
- Android Studio and an Android SDK for Android builds
- An Android or iOS device for on-device Stockfish analysis

## Run

```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```

To select a connected Android device explicitly:

```powershell
flutter devices
flutter run -d <device-id>
```

## Main features

- PGN import and move-by-move game review
- Stockfish analysis on Android and iOS
- Game summaries, evaluation graphs, and coach commentary
- Puzzle stages with local progress storage
- Local coach audio, board themes, and piece sets

Puzzle data is bundled in `assets/puzzles/starter_pack.json`. User preferences
and puzzle progress are stored locally on the device.
