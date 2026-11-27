import 'dart:async';
import 'dart:math' as math;

import 'package:multistockfish/multistockfish.dart';

import '../models/game_analysis.dart';

class StockfishService {
  Stockfish? _engine;
  Completer<void>? _engineReady;
  Completer<EngineEvaluation>? _activeSearch;
  int _latestCp = 0;
  int _latestMate = 0;
  bool _hasMateScore = false;
  String? _latestPv;
  int _latestDepth = 0;
  String _currentFenTurn = 'w';
  bool _cancelRequested = false;

  Future<void> start() async {
    if (_engine != null) return;

    final engine = await Stockfish.create(onStdout: _handleOutput);
    _engine = engine;
    if (_cancelRequested) throw const AnalysisCancelledException();

    // Stockfish.create() completes after the plugin's UCI handshake.
    // Wait for options to be accepted before the first position search.
    engine.stdin = 'setoption name Threads value 2';
    engine.stdin = 'setoption name Hash value 64';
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
      if (depthMatch != null) {
        _latestDepth = int.tryParse(depthMatch.group(1)!) ?? _latestDepth;
      }

      final scoreMatch = RegExp(r'\bscore\s+(cp|mate)\s+(-?\d+)').firstMatch(message);
      if (scoreMatch != null) {
        final score = int.tryParse(scoreMatch.group(2)!) ?? 0;
        _hasMateScore = scoreMatch.group(1) == 'mate';
        if (_hasMateScore) {
          _latestMate = score;
        } else {
          _latestCp = score;
        }
      }

      final pvMatch = RegExp(r'\bpv\s+(.+)$').firstMatch(message);
      if (pvMatch != null) _latestPv = pvMatch.group(1)?.trim();
      return;
    }

    if (message.startsWith('bestmove ')) {
      final bestMatch = RegExp(r'^bestmove\s+(\S+)').firstMatch(message);
      final best = bestMatch?.group(1);
      final sideSign = _currentFenTurn == 'b' ? -1 : 1;
      final bestMove = best == null || best == '(none)' || best == '0000' ? null : best;
      final terminalMate = bestMove == null && _hasMateScore && _latestMate == 0;
      final rawScore = terminalMate
          ? (_currentFenTurn == 'w' ? -1 : 1)
          : _hasMateScore
              ? _latestMate * sideSign
              : _latestCp * sideSign;
      final whiteCp = terminalMate
          ? (rawScore > 0 ? 100000 : -100000)
          : _hasMateScore
              ? (rawScore >= 0 ? 1 : -1) * (100000 - rawScore.abs() * 100)
              : rawScore;

      pending.complete(
        EngineEvaluation(
          whiteCentipawns: whiteCp,
          rawScore: rawScore,
          isMate: _hasMateScore,
          isTerminalMate: terminalMate,
          bestMove: bestMove,
          variation: (_latestPv ?? '').split(RegExp(r'\s+')).where((move) => move.isNotEmpty).toList(),
          depth: _latestDepth,
        ),
      );
      _activeSearch = null;
    }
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

  Future<EngineEvaluation> analyseFen(String fen, {required int moveTimeMs}) async {
    final engine = _engine;
    if (engine == null) throw StateError('Stockfish has not been started.');
    if (_activeSearch != null && !_activeSearch!.isCompleted) {
      throw StateError('A Stockfish search is already running.');
    }

    _latestCp = 0;
    _latestMate = 0;
    _hasMateScore = false;
    _latestPv = null;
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
          throw TimeoutException('Stockfish did not finish the current position in time.');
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
    } catch (_) {
      // Native engine shutdown should not prevent leaving the review screen.
    }
  }
}

class AnalysisCancelledException implements Exception {
  const AnalysisCancelledException();

  @override
  String toString() => 'Analysis cancelled by the user.';
}
