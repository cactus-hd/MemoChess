import 'dart:async';
import 'dart:developer' as developer;
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:multistockfish/multistockfish.dart';

import '../models/game_analysis.dart';

/// Owns one Stockfish process for an entire game review.
///
/// Stockfish is deliberately reused for every FEN in a game. Repeatedly
/// starting the native engine (or resetting it before every ply) is slow and
/// makes lifecycle races much more likely on mobile devices.
class StockfishService {
<<<<<<< HEAD
  static const analysisDepth = 18;
  static const variationCount = 3;
  static const moveTimeMilliseconds = 600;
  static const profileDescription =
      'Stockfish 19 · up to depth 18 · 600 ms/position · 3 lines · on device';

  static const _engineStartupTimeout = Duration(seconds: 30);
  static const _readyTimeout = Duration(seconds: 10);
  static const _searchTimeout = Duration(seconds: 10);
  static const _stopDrainTimeout = Duration(seconds: 3);

  // multistockfish allows only one live engine for each flavor. Serialize
  // leases across analyzer instances so a fast back/reopen cannot race the
  // previous screen's asynchronous dispose().
  static Future<void> _engineLeaseTail = Future<void>.value();
=======
  static const analysisNodeBudget = 8000;
  static const deepAnalysisNodeBudget = 20000;
  static const variationCount = 1;
  static const profileDescription =
      'Stockfish 19 · 8k quick / 20k targeted nodes · 1 line · on device';
  static const _searchTimeout = Duration(seconds: 30);
>>>>>>> 461ef3975dea6801165e4d99c289b0d5edf83092

  Stockfish? _engine;
  Completer<void>? _engineLeaseRelease;
  Completer<void>? _engineReady;
  Completer<EngineEvaluation>? _activeSearch;
<<<<<<< HEAD
  Completer<void>? _stopDrain;
=======
  void Function(int depth, int nodes)? _searchProgress;
>>>>>>> 461ef3975dea6801165e4d99c289b0d5edf83092
  final Map<int, _VariationState> _latestLines = {};

  int _latestDepth = 0;
  int _lastProgressNodes = 0;
  int _currentVariationCount = variationCount;
  int _currentNodeBudget = analysisNodeBudget;
  String _currentFenTurn = 'w';
  bool _cancelRequested = false;
  bool _disposing = false;
  bool _enginePoisoned = false;
  void Function(int depth)? _onDepth;

  Future<void> start() async {
    _ensureSupportedPlatform();
    if (_engine != null) {
      _ensureEngineUsable(_engine!);
      return;
    }
    if (_cancelRequested) throw const AnalysisCancelledException();
    await _acquireEngineLease();
    if (_cancelRequested) throw const AnalysisCancelledException();

    final Stockfish engine;
    try {
      // onStdout is installed before the native process starts. In 0.7.x,
      // create() itself performs the initial UCI handshake and returns ready.
      engine = await Stockfish.create(onStdout: _handleOutput).timeout(
        _engineStartupTimeout,
        onTimeout: () => throw TimeoutException(
          'Stockfish did not finish starting within '
          '${_engineStartupTimeout.inSeconds} seconds.',
        ),
      );
    } catch (error, stackTrace) {
      developer.log(
        'Stockfish initialization failed.',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }

    _engine = engine;
    engine.state.addListener(_handleEngineStateChanged);

    if (_cancelRequested) throw const AnalysisCancelledException();
    _ensureEngineUsable(engine);

    // Configure once per game. Stockfish.create() has already completed its
    // UCI handshake; isready below confirms that these options were applied.
    engine.stdin = 'setoption name Threads value 1';
    engine.stdin = 'setoption name Hash value 32';
    engine.stdin = 'setoption name MultiPV value $variationCount';
    engine.stdin = 'ucinewgame';
    await _waitUntilReady(engine);

    if (_cancelRequested) throw const AnalysisCancelledException();
    _ensureEngineUsable(engine);
  }

  void _ensureSupportedPlatform() {
    final supported =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    if (!supported) {
      throw UnsupportedError(
        'On-device Stockfish analysis is supported on Android and iOS only. '
        'Run Game Review on an Android emulator/device or an iPhone/iPad.',
      );
    }
  }

  Future<void> _acquireEngineLease() async {
    final previousLease = _engineLeaseTail;
    final release = Completer<void>();
    _engineLeaseTail = release.future;

    await previousLease;
    _engineLeaseRelease = release;
    if (_cancelRequested) {
      _releaseEngineLease();
      throw const AnalysisCancelledException();
    }
  }

  void _releaseEngineLease() {
    final release = _engineLeaseRelease;
    _engineLeaseRelease = null;
    if (release != null && !release.isCompleted) release.complete();
  }

  Future<void> _waitUntilReady(Stockfish engine) async {
    final ready = Completer<void>();
    _engineReady = ready;
    try {
      engine.stdin = 'isready';
      await ready.future.timeout(
        _readyTimeout,
        onTimeout: () => throw TimeoutException(
          'Stockfish did not respond to isready. ${_diagnostics(engine)}',
        ),
      );
    } finally {
      if (identical(_engineReady, ready)) _engineReady = null;
    }
    if (_cancelRequested) throw const AnalysisCancelledException();
  }

  void _handleEngineStateChanged() {
    final engine = _engine;
    if (engine == null || _disposing) return;

    final state = engine.state.value;
    if (state == StockfishState.error || state == StockfishState.disposed) {
      final error = StateError(
        'Stockfish entered the ${state.name} state. ${_diagnostics(engine)}',
      );
      final ready = _engineReady;
      if (ready != null && !ready.isCompleted) {
        ready.completeError(error, StackTrace.current);
      }
      final search = _activeSearch;
      if (search != null && !search.isCompleted) {
        search.completeError(error, StackTrace.current);
      }
    }
  }

  String _diagnostics(Stockfish engine) {
    final diagnostic = engine.diagnostics;
    final details = <String>[
      'state=${engine.state.value.name}',
      'phase=${diagnostic.phase}',
      'step=${diagnostic.step}',
      'elapsed=${diagnostic.elapsed.inMilliseconds}ms',
      'looksStuck=${diagnostic.looksStuck}',
    ];
    final lastError = diagnostic.lastError;
    if (lastError != null && lastError.trim().isNotEmpty) {
      details.add('nativeError=$lastError');
    }
    return details.join(', ');
  }

  void _ensureEngineUsable(Stockfish engine) {
    if (_enginePoisoned) {
      throw StateError('The Stockfish session is no longer safe to reuse.');
    }
    if (engine.state.value != StockfishState.ready) {
      throw StateError(
        'Stockfish is not ready. ${_diagnostics(engine)}',
      );
    }
  }

  void _handleOutput(String line) {
    final message = line.trim();
    if (message.isEmpty) return;

    if (message == 'readyok') {
      final ready = _engineReady;
      if (ready != null && !ready.isCompleted) ready.complete();
      return;
    }

    if (message.startsWith('bestmove')) {
      final drain = _stopDrain;
      if (drain != null && !drain.isCompleted) drain.complete();

<<<<<<< HEAD
      final pending = _activeSearch;
      if (pending == null || pending.isCompleted) return;

=======
    if (message.startsWith('info ')) {
      final depthMatch = RegExp(r'\bdepth\s+(\d+)').firstMatch(message);
      final depth = int.tryParse(depthMatch?.group(1) ?? '0') ?? 0;
      if (depthMatch == null) return;
      _latestDepth = math.max(_latestDepth, depth);
      final nodesMatch = RegExp(r'\bnodes\s+(\d+)').firstMatch(message);
      final nodes = int.tryParse(nodesMatch?.group(1) ?? '') ?? 0;
      if (nodes > _lastProgressNodes) {
        _lastProgressNodes = nodes;
        _searchProgress?.call(depth, nodes);
      }

      final rankMatch = RegExp(r'\bmultipv\s+(\d+)').firstMatch(message);
      final rank = int.tryParse(rankMatch?.group(1) ?? '1') ?? 1;
      final variation = _latestLines.putIfAbsent(
        rank,
        () => _VariationState(rank: rank),
      );
      if (depth < variation.depth) return;
      if (depth > variation.depth) {
        variation
          ..score = null
          ..isMate = false
          ..moves = const []
          ..depth = depth;
      }
      final variationNodesMatch = RegExp(
        r'\bnodes\s+(\d+)',
      ).firstMatch(message);
      variation.nodes =
          int.tryParse(variationNodesMatch?.group(1) ?? '') ?? variation.nodes;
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
      return;
    }

    if (message.startsWith('bestmove ')) {
>>>>>>> 461ef3975dea6801165e4d99c289b0d5edf83092
      final bestMatch = RegExp(r'^bestmove\s+(\S+)').firstMatch(message);
      final token = bestMatch?.group(1);
      final bestMove =
          token == null || token == '(none)' || token == '0000' ? null : token;
      final sideSign = _currentFenTurn == 'b' ? -1 : 1;
      final principal = _latestLines[1];
      final principalScore = principal?.score ?? 0;
      final principalIsMate = principal?.isMate ?? false;
      final terminalMate =
          bestMove == null && principalIsMate && principalScore == 0;
      if (bestMove != null && principal?.score == null) {
        pending.completeError(
          StateError('Stockfish returned a best move without an evaluation.'),
        );
        _activeSearch = null;
        return;
      }
      final terminalDraw =
          bestMove == null && !terminalMate && principal?.score == null;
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
      final principalDepth = principal?.depth ?? _latestDepth;
      final alternatives =
          _latestLines.values
              .where(
                (variation) =>
                    variation.score != null &&
                    variation.depth == principalDepth,
              )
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
          isTerminalDraw: terminalDraw,
          bestMove: bestMove,
          variation:
              principalLine.isEmpty
                  ? (principal?.moves ?? const [])
                  : principalLine.first.moves,
          depth: principalDepth,
          alternativeLines: alternatives,
          nodes: principal?.nodes ?? _lastProgressNodes,
          profileId:
              'stockfish-mobile-nodes-$_currentNodeBudget-multipv-$_currentVariationCount',
        ),
      );
      _activeSearch = null;
      _onDepth = null;
      return;
    }

    final pending = _activeSearch;
    if (pending == null || pending.isCompleted) return;

    if (message.startsWith('info ')) {
      final depthMatch = RegExp(r'\bdepth\s+(\d+)').firstMatch(message);
      if (depthMatch == null) return;

      final depth = int.tryParse(depthMatch.group(1) ?? '') ?? 0;
      if (depth <= 0) return;
      _latestDepth = math.max(_latestDepth, depth);
      _onDepth?.call(_latestDepth);

      final rankMatch = RegExp(r'\bmultipv\s+(\d+)').firstMatch(message);
      final rank = int.tryParse(rankMatch?.group(1) ?? '1') ?? 1;
      if (rank < 1 || rank > variationCount) return;

      final variation = _latestLines.putIfAbsent(
        rank,
        () => _VariationState(rank: rank),
      );
      if (depth < variation.depth) return;
      if (depth > variation.depth) {
        variation
          ..score = null
          ..isMate = false
          ..moves = const []
          ..depth = depth;
      }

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
      nodes: variation.nodes,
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

  /// Analyses one FEN. The same engine stays alive across the whole game.
  Future<EngineEvaluation> analyseFen(
    String fen, {
    void Function(int depth)? onDepth,
  }) async {
    final engine = _engine;
    if (engine == null) throw StateError('Stockfish has not been started.');
    _ensureEngineUsable(engine);
    if (_cancelRequested) throw const AnalysisCancelledException();
    if (_activeSearch != null && !_activeSearch!.isCompleted) {
      throw StateError('A Stockfish search is already running.');
    }

    final fenParts = fen.trim().split(RegExp(r'\s+'));
    if (fenParts.length < 2 || !{'w', 'b'}.contains(fenParts[1])) {
      throw FormatException('Invalid FEN turn field: $fen');
    }

    _latestLines.clear();
    _latestDepth = 0;
    _currentFenTurn = fenParts[1];
    _onDepth = onDepth;

    final completer = Completer<EngineEvaluation>();
    _activeSearch = completer;

    try {
      // Do not send ucinewgame/isready for every ply. A position command is
      // sufficient after the previous bestmove, and lets Stockfish retain its
      // transposition table for faster analysis of neighbouring positions.
      engine.stdin = 'position fen ${fen.trim()}';
      engine.stdin =
          'go depth $analysisDepth movetime $moveTimeMilliseconds';

      return await completer.future.timeout(_searchTimeout);
    } on TimeoutException {
      // A timed-out UCI search must be stopped and drained before the process
      // can receive another position. The caller then disposes this session.
      final drain = Completer<void>();
      _stopDrain = drain;
      try {
        engine.stdin = 'stop';
        await drain.future.timeout(_stopDrainTimeout);
      } catch (error, stackTrace) {
        _enginePoisoned = true;
        developer.log(
          'Stockfish did not return bestmove after stop.',
          error: error,
          stackTrace: stackTrace,
        );
      } finally {
        if (identical(_stopDrain, drain)) _stopDrain = null;
      }

      throw TimeoutException(
        'Stockfish did not finish this position within '
        '${_searchTimeout.inSeconds} seconds. ${_diagnostics(engine)}',
      );
    } finally {
      if (identical(_activeSearch, completer)) _activeSearch = null;
      _onDepth = null;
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
      _onDepth = null;
      active.completeError(const AnalysisCancelledException());
<<<<<<< HEAD
      try {
        _engine?.stdin = 'stop';
      } catch (error, stackTrace) {
        developer.log(
          'Could not stop the active Stockfish search.',
          error: error,
          stackTrace: stackTrace,
        );
      }
=======
      _engine?.stdin = 'stop';
    }
  }

  Future<EngineEvaluation> analyseFen(
    String fen, {
    void Function(int depth, int nodes)? onProgress,
    String? initialFen,
    List<String> historyMoves = const [],
    int nodeBudget = analysisNodeBudget,
    int variationCount = StockfishService.variationCount,
  }) async {
    final engine = _engine;
    if (engine == null) throw StateError('Stockfish has not been started.');
    if (_activeSearch != null && !_activeSearch!.isCompleted) {
      throw StateError('A Stockfish search is already running.');
    }

    if (variationCount < 1) {
      throw ArgumentError.value(
        variationCount,
        'variationCount',
        'Must be at least one.',
      );
    }
    if (nodeBudget < 1) {
      throw ArgumentError.value(nodeBudget, 'nodeBudget', 'Must be positive.');
    }
    _currentNodeBudget = nodeBudget;
    if (_currentVariationCount != variationCount) {
      engine.stdin = 'setoption name MultiPV value $variationCount';
      await _waitUntilReady(engine);
      _currentVariationCount = variationCount;
    }
    _latestLines.clear();
    _latestDepth = 0;
    _lastProgressNodes = 0;
    final fenParts = fen.trim().split(RegExp(r'\s+'));
    _currentFenTurn = fenParts.length > 1 ? fenParts[1] : 'w';
    _searchProgress = onProgress;
    final completer = Completer<EngineEvaluation>();
    _activeSearch = completer;

    engine.stdin = positionCommand(
      fen: fen,
      initialFen: initialFen,
      historyMoves: historyMoves,
    );
    engine.stdin = 'go nodes $nodeBudget';

    try {
      return await completer.future.timeout(
        _searchTimeout,
        onTimeout: () {
          engine.stdin = 'stop';
          throw TimeoutException(
            'Stockfish did not finish its $nodeBudget-node search in time.',
          );
        },
      );
    } finally {
      if (identical(_activeSearch, completer)) _activeSearch = null;
      _searchProgress = null;
>>>>>>> 461ef3975dea6801165e4d99c289b0d5edf83092
    }
  }

  static String positionCommand({
    required String fen,
    String? initialFen,
    List<String> historyMoves = const [],
  }) {
    final start = (initialFen ?? fen).trim();
    if (historyMoves.isEmpty) return 'position fen $start';
    return 'position fen $start moves ${historyMoves.join(' ')}';
  }

  Future<void> dispose() async {
    final engine = _engine;
    _engine = null;
    _disposing = true;

    final active = _activeSearch;
    _activeSearch = null;
    if (active != null && !active.isCompleted) {
      active.completeError(const AnalysisCancelledException());
    }

    _engineReady = null;
    _stopDrain = null;
    _onDepth = null;
    if (engine == null) {
      _releaseEngineLease();
      return;
    }

    engine.state.removeListener(_handleEngineStateChanged);
    try {
      if (engine.state.value == StockfishState.ready) {
        engine.stdin = 'stop';
      }
      await engine.dispose();
    } catch (error, stackTrace) {
      developer.log(
        'Could not shut down Stockfish cleanly. ${_diagnostics(engine)}',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      _releaseEngineLease();
    }
  }
}

class _VariationState {
  _VariationState({required this.rank});

  final int rank;
  int? score;
  bool isMate = false;
  int depth = 0;
  int nodes = 0;
  List<String> moves = const [];
}

class AnalysisCancelledException implements Exception {
  const AnalysisCancelledException();

  @override
  String toString() => 'Analysis cancelled by the user.';
}
