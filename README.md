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
- Four distinctive coaches, each with a voice preview.
- PGN import, multiple board and piece themes, and game-mode recognition.
- Private by design: no account, cloud upload, or Chess.com connection.

## Run it

Requires Flutter 3.29+ and Dart 3.7+.

```bash
flutter pub get
flutter run
```

Android and iOS are supported; iOS builds require macOS and Xcode. The bundled Stockfish engine does not currently support web or desktop.

---

## Import a game

1. Open ChessMemo and choose to import a PGN.
2. Export a **standard-chess PGN** from Chess.com or any other site/app.
3. Paste the PGN into ChessMemo.
4. Analysis runs entirely on your device — no upload, no waiting on a server.
5. Step through the moves, read the labels, and let your chosen coach explain the turning points.

> Chess variants (Chess960, etc.) and non-standard PGNs are not guaranteed to be supported.

---
## The coaches

Each coach has a distinct voice and a short voice preview so you can pick before you commit.

<table>
  <tr>
    <th align="center" width="25%">Coach</th>
    <th align="center" width="25%">Style</th>
    <th align="center" width="50%">Best for</th>
  </tr>
  <tr>
    <td align="center">
      <img src="assets/coach/gothamchess.png" width="100" alt="banana"><br>
      <strong>Gotham chess</strong>
    </td>
    <td>Eccentric, humorous, and highly encouraging. Focuses on keeping the game fun.</td>
   
  </tr>
  <tr>
    <td align="center">
      <img src="assets/coach/gugugulab.png" width="100" alt="cowboy_hamster"><br>
      <strong>gugu gulab</strong>
    </td>
    <td>Blunt, aggressive, and tactical. Shoots straight and doesn't sugarcoat blunders.</td>
  
  </tr>
  <tr>
    <td align="center">
      <img src="assets/coach/ms.wilson.png" width="100" alt="anime_girl"><br>
      <strong>Ms.wilson</strong>
    </td>
    <td>Calm, analytical, and methodical. Breaks down positional nuances step-by-step.</td>
   
  </tr>
  <tr>
    <td align="center">
      <img src="assets/coach/nilla.png" width="100" alt="parrot"><br>
      <strong>nilla</strong>
    </td>
    <td>Energetic, pattern-focused, and repetitive (in a good way!). Drills opening lines and tactical motifs.</td>
    
  </tr>
</table>


---


## Customization

- **Board themes & piece sets** — add assets and register them in the theme list.
- **Coaches** — each coach is defined by its prompt/personality config plus a voice-preview asset.
- **Analysis depth** — engine search settings are configurable in the engine layer; higher depth means slower analysis and more battery use.

---


## License

See the [LICENSE](LICENSE) file for the project's license terms.

Bundled third-party components and their licenses are listed in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

---

## Acknowledgments

- [Stockfish](https://stockfishchess.org/) — the engine that makes local analysis possible
- [dartchess](https://pub.dev/packages/dartchess) — chess rules and PGN handling
- [multistockfish](https://pub.dev/packages/multistockfish) — Stockfish bindings for Flutter
- [Flutter](https://flutter.dev/) — the UI framework

---

<p align="center">
  <em>Review smarter. Play stronger.</em>
</p>
