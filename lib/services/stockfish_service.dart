import 'dart:async';
import 'dart:developer' as developer;
import 'dart:math' as math;

import 'package:multistockfish/multistockfish.dart';

import '../models/game_analysis.dart';

class StockfishService {
  Stockfish? _engine;
  Completer<void>? _engineReady;
  Completer<EngineEvaluation>? _activeSearch;
  final Map<int, _VariationState> _latestLines = {};
  int _latestDepth = 0;
  String _currentFenTurn = 'w';
  bool _cancelRequested = false;

  Future<void> start({int multiPv = 1}) async {
    if (multiPv < 1 || multiPv > 3) {
      throw ArgumentError.value(multiPv, 'multiPv', 'Must be between 1 and 3.');
    }
    if (_engine != null) return;

    final engine = await Stockfish.create(onStdout: _handleOutput);
    _engine = engine;
    if (_cancelRequested) throw const AnalysisCancelledException();

    engine.stdin = 'setoption name Threads value 2';
    engine.stdin = 'setoption name Hash value 64';
    engine.stdin = 'setoption name MultiPV value $multiPv';
    final ready = Completer<void>();
    _engineReady = ready;
    engine.stdin = 'isready';
    await ready.future.timeout(const Duration(seconds: 12));
    _engineReady = null;
    if (_cancelRequested) throw const AnalysisCancelledException();
  }

  void _handleOutput(String line) {
    final message = line.trim();
    if (message == 'readyok') {
      final ready = _engineReady;
      if (ready != null && !ready.isCompleted) ready.complete();
      return;
    }

    final pending = _activeSearch;
    if (pending == null || pending.isCompleted) return;

    if (message.startsWith('info ')) {
      final depthMatch = RegExp(r'\bdepth\s+(\d+)').firstMatch(message);
      final depth = int.tryParse(depthMatch?.group(1) ?? '0') ?? 0;
      if (depthMatch != null) {
        _latestDepth = math.max(_latestDepth, depth);
      }

      final rankMatch = RegExp(r'\bmultipv\s+(\d+)').firstMatch(message);
      final rank = int.tryParse(rankMatch?.group(1) ?? '1') ?? 1;
      final variation = _latestLines.putIfAbsent(
        rank,
        () => _VariationState(rank: rank),
      );
      final scoreMatch = RegExp(
        r'\bscore\s+(cp|mate)\s+(-?\d+)',
      ).firstMatch(message);
      if (scoreMatch != null) {
        variation.isMate = scoreMatch.group(1) == 'mate';
        variation.score = int.tryParse(scoreMatch.group(2)!);
      }
      final pvMatch = RegExp(r'\bpv\s+(.+)$').firstMatch(message);
      if (pvMatch != null) {
        variation.moves = pvMatch
            .group(1)!
            .trim()
            .split(RegExp(r'\s+'))
            .where((move) => move.isNotEmpty)
            .toList(growable: false);
      }
      variation.depth = math.max(variation.depth, depth);
      return;
    }

    if (message.startsWith('bestmove ')) {
      final bestMatch = RegExp(r'^bestmove\s+(\S+)').firstMatch(message);
      final best = bestMatch?.group(1);
      final bestMove =
          best == null || best == '(none)' || best == '0000' ? null : best;
      final sideSign = _currentFenTurn == 'b' ? -1 : 1;
      final principal = _latestLines[1];
      final principalScore = principal?.score ?? 0;
      final principalIsMate = principal?.isMate ?? false;
      final terminalMate =
          bestMove == null && principalIsMate && principalScore == 0;
      final rawScore =
          terminalMate
              ? (_currentFenTurn == 'w' ? -1 : 1)
              : principalScore * sideSign;
      final whiteCp =
          terminalMate
              ? (rawScore > 0 ? 100000 : -100000)
              : _whiteCentipawns(
                score: principalScore,
                isMate: principalIsMate,
                sideSign: sideSign,
              );
      final alternatives =
          _latestLines.values
              .where((variation) => variation.score != null)
              .map((variation) => _toEngineVariation(variation, sideSign))
              .toList()
            ..sort((first, second) => first.rank.compareTo(second.rank));
      final principalLine = alternatives.where((line) => line.rank == 1);

      pending.complete(
        EngineEvaluation(
          whiteCentipawns: whiteCp,
          rawScore: rawScore,
          isMate: principalIsMate,
          isTerminalMate: terminalMate,
          bestMove: bestMove,
          variation:
              principalLine.isEmpty
                  ? (principal?.moves ?? const [])
                  : principalLine.first.moves,
          depth: principal?.depth ?? _latestDepth,
          alternativeLines: alternatives,
        ),
      );
      _activeSearch = null;
    }
  }

  EngineVariation _toEngineVariation(_VariationState variation, int sideSign) {
    final score = variation.score!;
    final whiteScore = score * sideSign;
    return EngineVariation(
      rank: variation.rank,
      whiteCentipawns: _whiteCentipawns(
        score: score,
        isMate: variation.isMate,
        sideSign: sideSign,
      ),
      rawScore: whiteScore,
      isMate: variation.isMate,
      bestMove: variation.moves.isEmpty ? null : variation.moves.first,
      moves: variation.moves,
      depth: variation.depth,
    );
  }

  int _whiteCentipawns({
    required int score,
    required bool isMate,
    required int sideSign,
  }) {
    final whiteScore = score * sideSign;
    if (!isMate) return whiteScore;
    final magnitude = math.max(1, 100000 - whiteScore.abs() * 100);
    return (whiteScore >= 0 ? 1 : -1) * magnitude;
  }

  void cancelCurrentSearch() {
    _cancelRequested = true;

    final ready = _engineReady;
    if (ready != null && !ready.isCompleted) {
      ready.completeError(const AnalysisCancelledException());
      _engineReady = null;
    }

    final active = _activeSearch;
    if (active != null && !active.isCompleted) {
      _activeSearch = null;
      active.completeError(const AnalysisCancelledException());
      _engine?.stdin = 'stop';
    }
  }

  Future<EngineEvaluation> analyseFen(
    String fen, {
    required int moveTimeMs,
  }) async {
    final engine = _engine;
    if (engine == null) throw StateError('Stockfish has not been started.');
    if (_activeSearch != null && !_activeSearch!.isCompleted) {
      throw StateError('A Stockfish search is already running.');
    }

    _latestLines.clear();
    _latestDepth = 0;
    final fenParts = fen.trim().split(RegExp(r'\s+'));
    _currentFenTurn = fenParts.length > 1 ? fenParts[1] : 'w';
    final completer = Completer<EngineEvaluation>();
    _activeSearch = completer;

    engine.stdin = 'position fen $fen';
    engine.stdin = 'go movetime ${math.max(80, moveTimeMs).toInt()}';

    try {
      return await completer.future.timeout(
        Duration(milliseconds: math.max(7000, moveTimeMs * 15).toInt()),
        onTimeout: () {
          engine.stdin = 'stop';
          throw TimeoutException(
            'Stockfish did not finish the current position in time.',
          );
        },
      );
    } finally {
      if (identical(_activeSearch, completer)) _activeSearch = null;
    }
  }

  Future<void> dispose() async {
    final engine = _engine;
    _engine = null;
    _activeSearch = null;
    _engineReady = null;
    if (engine == null) return;
    try {
      engine.stdin = 'stop';
      await engine.dispose();
    } catch (error, stackTrace) {
      developer.log(
        'Could not shut down Stockfish cleanly.',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}

class _VariationState {
  _VariationState({required this.rank});

  final int rank;
  int? score;
  bool isMate = false;
  int depth = 0;
  List<String> moves = const [];
}

class AnalysisCancelledException implements Exception {
  const AnalysisCancelledException();

  @override
  String toString() => 'Analysis cancelled by the user.';
}
