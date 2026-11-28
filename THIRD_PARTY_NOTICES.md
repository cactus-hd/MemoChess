# Third-party notices

ChessMemo depends on and incorporates the following open-source software at build time:

| Component | Use | Licence |
|---|---|---|
| `dartchess` by Lichess | PGN parsing, SAN/UCI moves, legal chess positions and FEN snapshots | GPL-3.0 |
| `multistockfish` by Lichess | Bundled Stockfish 19 engine for local Android/iOS analysis | GPL-3.0 |
| Stockfish | Chess analysis engine bundled through `multistockfish` | GPL-3.0 |
| `shared_preferences` by Flutter | Local storage of the selected coach | BSD-3-Clause |
| Lichess Puzzle Database | Offline puzzle seed data | Public Domain / CC0-1.0 |

Project pages:

- https://pub.dev/packages/dartchess
- https://pub.dev/packages/multistockfish
- https://stockfishchess.org/
- https://pub.dev/packages/shared_preferences
- https://database.lichess.org/#puzzles
- https://huggingface.co/datasets/Lichess/chess-puzzles

A copy of GNU GPL v3 is included at [`licenses/GPL-3.0.txt`](licenses/GPL-3.0.txt). The GPL components can impose source-distribution and other obligations when you distribute an app containing them. Do not assume this project can be shipped as a closed-source binary without reviewing the applicable licence texts and the exact versions resolved in `pubspec.lock`. Include the required licence texts, notices and corresponding source when required. This note is informational, not legal advice.

The chess boards, coach characters, piece sprites, move-rating icons and game-mode images were supplied by the project owner in `chess assets (2).zip`. Their copyright and redistribution status were not independently verified.

ChessMemo's offline puzzle seed is derived from the Lichess Puzzle Database. The database is public domain; the mirrored dataset identifies its licence as CC0-1.0. ChessMemo is an independent project and is not affiliated with or endorsed by Lichess.
