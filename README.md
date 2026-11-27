<p align="center">
  <img src="assets/logo.png" width="72" alt="ChessMemo logo">
  <br>
  <strong>ChessMemo</strong>
  <br>
  <em>Review smarter. Play stronger.</em>
</p>

<p align="center">
  <img src="docs/chessmemo-showcase.gif" width="100%" alt="Animated ChessMemo game review with a moving piece, engine evaluation, move rating, and coach">
</p>

<p align="center">
  <strong>Your games stay yours.</strong> Analyze chess PGNs locally with Stockfish, explore every move, and learn with a coach that fits your style.
</p>

## What you get

- On-device analysis, move ratings, best-move suggestions, and an interactive review board.
- Seven distinctive coaches, each with a voice preview.
- PGN import, multiple board and piece themes, and game-mode recognition.
- Private by design: no account, cloud upload, or Chess.com connection.

## Run it

Requires Flutter 3.29+ and Dart 3.7+.

```bash
flutter pub get
flutter run
```

Android and iOS are supported; iOS builds require macOS and Xcode. The bundled Stockfish engine does not currently support web or desktop.

## Import a game

Export a standard-chess PGN from Chess.com or another site, then paste it into ChessMemo. Analysis runs on your device. Move labels are ChessMemo estimates—not Chess.com's proprietary ratings.

## Built with

Flutter · Dart · [dartchess](https://pub.dev/packages/dartchess) · [multistockfish](https://pub.dev/packages/multistockfish)

See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for license information.
