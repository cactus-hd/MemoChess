# ChessMemo analysis notes

## Evaluation flow

For a game with `N` plies, the parser produces `N + 1` valid FEN positions. ChessMemo runs one Stockfish search per FEN. Each engine score is normalised to White's point of view.

For the move at index `i`:

- `before` is the evaluation for `positions[i]`.
- `after` is the evaluation for `positions[i + 1]`.
- For White, loss = `beforeWhiteCp - afterWhiteCp`.
- For Black, loss = `afterWhiteCp - beforeWhiteCp`.
- Negative loss is clamped to zero.

A move matching the engine's top UCI move is marked Best. Otherwise, ChessMemo currently uses these centipawn-loss buckets:

| Classification | Centipawn loss |
|---|---:|
| Excellent | 0–8 |
| Good | 9–25 |
| Inaccuracy | 26–60 |
| Mistake | 61–120 |
| Blunder | 121+ |

The accuracy estimate is `100 * exp(-loss / 360)`, averaged separately for each side. This is a simple product heuristic for relative feedback, not an attempt to reproduce Chess.com's undisclosed official formula.

## UCI search

`StockfishService` creates one local Stockfish engine, sets Threads=2 and Hash=64 MB, then sends a `position fen ...` and `go movetime ...` pair for each stored position. It consumes `info` and `bestmove` lines from the engine's output callback. The native engine is disposed when the review finishes or fails.

## Known limitations

- Only the PGN mainline is converted to a review; side variations are ignored.
- Only standard chess is accepted. Chess960 and variant games are rejected.
- Current move labels are centipawn-loss based. Special Chess.com labels such as Brilliant, Great, Miss, and Book need additional position-aware rules / opening data and are not inferred from loss alone.
- The engine's compact embedded NNUE and configured time budget affect analysis strength. A deeper search can produce a different evaluation and best move.
