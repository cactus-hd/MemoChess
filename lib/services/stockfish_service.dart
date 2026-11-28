import 'dart:async';
import 'dart:developer' as developer;
import 'dart:math' as math;

import 'package:multistockfish/multistockfish.dart';

import '../models/game_analysis.dart';

class StockfishService {
  static const analysisNodeBudget = 8000;
  static const deepAnalysisNodeBudget = 20000;
  static const variationCount = 1;
  static const profileDescription =
      'Stockfish 19 · 8k quick / 20k targeted nodes · 1 line · on device';
  static const _searchTimeout = Duration(seconds: 30);

  Stockfish? _engine;
  Completer<void>? _engineReady;
  Completer<EngineEvaluation>? _activeSearch;
  void Function(int depth, int nodes)? _searchProgress;
  final Map<int, _VariationState> _latestLines = {};
  int _latestDepth = 0;
  int _lastProgressNodes = 0;
  int _currentVariationCount = variationCount;
  int _currentNodeBudget = analysisNodeBudget;
  String _currentFenTurn = 'w';
  bool _cancelRequested = false;

  Future<void> start() async {
    if (_engine != null) return;

    final engine = await Stockfish.create(onStdout: _handleOutput);
    _engine = engine;
    if (_cancelRequested) throw const AnalysisCancelledException();

    engine.stdin = 'setoption name Threads value 1';
    engine.stdin = 'setoption name Hash value 32';
    engine.stdin = 'setoption name MultiPV value $variationCount';
    engine.stdin = 'ucinewgame';
    await _waitUntilReady(engine);
    if (_cancelRequested) throw const AnalysisCancelledException();
  }

  Future<void> _waitUntilReady(Stockfish engine) async {
    final ready = Completer<void>();
    _engineReady = ready;
    engine.stdin = 'isready';
    try {
      await ready.future.timeout(const Duration(seconds: 12));
    } finally {
      if (identical(_engineReady, ready)) _engineReady = null;
    }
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
  int nodes = 0;
  List<String> moves = const [];
}

class AnalysisCancelledException implements Exception {
  const AnalysisCancelledException();

  @override
  String toString() => 'Analysis cancelled by the user.';
}
