import 'dart:async';

import 'package:dartchess/dartchess.dart';
import 'package:flutter/foundation.dart';

import '../models/puzzle_record.dart';
import '../models/puzzle_stage.dart';

enum PuzzleMoveResult { illegal, incorrect, correct, solved }

class PuzzleHint {
  const PuzzleHint({
    required this.level,
    required this.text,
    this.highlightedSquare,
    this.revealedMove,
  });

  final int level;
  final String text;
  final String? highlightedSquare;
  final String? revealedMove;
}

class PuzzleSessionController extends ChangeNotifier {
  PuzzleSessionController({
    required this.stage,
    required List<PuzzleRecord> puzzles,
  }) : puzzles = List.unmodifiable(puzzles) {
    if (puzzles.length != stage.normalPuzzleCount + 1 ||
        puzzles.last.isBoss != true ||
        puzzles.take(stage.normalPuzzleCount).any((puzzle) => puzzle.isBoss)) {
      throw ArgumentError(
        'A session must contain normal puzzles followed by a boss.',
      );
    }
    _loadPuzzle();
  }

  final PuzzleStage stage;
  final List<PuzzleRecord> puzzles;

  late PuzzleRecord _currentPuzzle;
  late Position _position;
  int _puzzleIndex = 0;
  int _solutionIndex = 0;
  int _mistakes = 0;
  int _hintLevel = 0;
  bool _revealed = false;
  bool _completed = false;
  bool _skipped = false;
  bool _isReplying = false;
  bool _disposed = false;
  String? _lastMove;
  String? _transitionFromFen;

  PuzzleRecord get currentPuzzle => _currentPuzzle;
  int get puzzleNumber => _puzzleIndex + 1;
  int get totalPuzzles => puzzles.length;
  int get mistakes => _mistakes;
  int get hintLevel => _hintLevel;
  bool get isCompleted => _completed;
  bool get isReplying => _isReplying;
  bool get wasSkipped => _skipped;
  bool get wasRevealed => _revealed;
  bool get isBoss => _currentPuzzle.isBoss;
  bool get isSessionComplete => _puzzleIndex >= puzzles.length;
  String get fen => _position.fen;
  String? get lastMove => _lastMove;
  String? get transitionFromFen => _transitionFromFen;
  int get solvedNormalCount =>
      results.where((result) => !result.isBoss && result.stars > 0).length;
  bool get bossSolved =>
      results.any((result) => result.isBoss && result.stars > 0);
  int get totalStars =>
      results.fold(0, (total, result) => total + result.stars);
  List<PuzzleResult> get results => List.unmodifiable(_results);

  final List<PuzzleResult> _results = [];
  final Set<String> _resolvedPuzzleIds = {};

  String get themeLabel {
    if (stage.themeIds.isEmpty) return 'Mixed tactics';
    const labels = {
      'mateIn1': 'Mate in One',
      'mateIn2': 'Mate in Two',
      'hangingPiece': 'Loose Pieces',
      'fork': 'Fork',
      'pin': 'Pin',
      'skewer': 'Skewer',
      'discoveredAttack': 'Discovered Attack',
      'backRankMate': 'Back Rank Mate',
      'doubleCheck': 'Double Check',
      'trappedPiece': 'Trapped Piece',
      'capturingDefender': 'Capture the Defender',
      'deflection': 'Deflection',
      'attraction': 'Attraction',
      'discoveredCheck': 'Discovered Check',
      'promotion': 'Promotion',
      'underPromotion': 'Underpromotion',
      'defensiveMove': 'Defence',
      'equality': 'Hold the Position',
      'sacrifice': 'Sacrifice',
      'clearance': 'Clearance',
      'interference': 'Interference',
      'quietMove': 'Quiet Move',
      'intermezzo': 'In-between Move',
      'zugzwang': 'Zugzwang',
    };
    if (_currentPuzzle.themeIds.isEmpty) return 'Tactics';
    return labels[_currentPuzzle.themeIds.first] ?? 'Tactics';
  }

  Set<String> legalTargetsFrom(String fromSquare) {
    final square = Square.parse(fromSquare);
    if (square == null) return const {};
    return (makeLegalMoves(_position)[square] ?? const <Square>{})
        .map((target) => target.name)
        .toSet();
  }

  List<String> promotionChoices(String fromSquare, String toSquare) {
    final choices = <String>[];
    for (final role in ['q', 'r', 'b', 'n']) {
      final move = Move.parse('$fromSquare$toSquare$role');
      if (move != null && _position.isLegal(move)) choices.add(role);
    }
    return choices;
  }

  Future<PuzzleMoveResult> submitMove(
    String fromSquare,
    String toSquare, {
    String promotion = 'q',
  }) {
    if (_completed || isSessionComplete || _isReplying) {
      return Future.value(PuzzleMoveResult.illegal);
    }
    final from = Square.parse(fromSquare);
    final to = Square.parse(toSquare);
    if (from == null || to == null) {
      return Future.value(PuzzleMoveResult.illegal);
    }

    final expectedUci = _currentPuzzle.solutionMoves[_solutionIndex];
    final proposedUci = '$fromSquare$toSquare$promotion';
    final plainUci = '$fromSquare$toSquare';
    final parsedExpectedMove = Move.parse(expectedUci);
    final expectedMove =
        parsedExpectedMove is NormalMove
            ? _position.normalizeMove(parsedExpectedMove)
            : parsedExpectedMove;
    Move? move = Move.parse(proposedUci);
    if (move == null || !_position.isLegal(move)) {
      move = Move.parse(plainUci);
    }
    if (move == null || !_position.isLegal(move)) {
      return Future.value(PuzzleMoveResult.illegal);
    }
    if (move is NormalMove) {
      move = _position.normalizeMove(move);
    }

    if (stage.id <= 3) {
      final nextPosition = _position.makeSan(move).$1;
      if (nextPosition.isCheckmate) {
        _applyUserMove(move);
        _completePuzzle();
        return Future.value(PuzzleMoveResult.solved);
      }
      _mistakes++;
      notifyListeners();
      return Future.value(PuzzleMoveResult.incorrect);
    }

    if (expectedMove == null || move.uci != expectedMove.uci) {
      _mistakes++;
      notifyListeners();
      return Future.value(PuzzleMoveResult.incorrect);
    }

    _applyUserMove(move);
    notifyListeners();
    return _finishCorrectMove();
  }

  Future<PuzzleMoveResult> _finishCorrectMove() async {
    await _playOpponentReplies();
    if (_disposed) return PuzzleMoveResult.illegal;
    if (_solutionIndex >= _currentPuzzle.solutionMoves.length) {
      _completePuzzle();
      return PuzzleMoveResult.solved;
    }
    notifyListeners();
    return PuzzleMoveResult.correct;
  }

  Future<PuzzleHint> requestHint() async {
    if (_completed || isSessionComplete) {
      throw StateError('Hints are unavailable after the puzzle is resolved.');
    }
    _hintLevel = (_hintLevel + 1).clamp(1, 3).toInt();
    final expected = _currentPuzzle.solutionMoves[_solutionIndex];
    final sourceSquare = expected.substring(0, 2);
    final text = _conceptHint();
    final hint = PuzzleHint(
      level: _hintLevel,
      text: text,
      highlightedSquare: _hintLevel >= 2 ? sourceSquare : null,
      revealedMove: _hintLevel == 3 ? expected : null,
    );
    if (_hintLevel == 3) {
      _revealed = true;
      final move = Move.parse(expected);
      if (move == null || !_position.isLegal(move)) {
        throw StateError('The saved puzzle solution is no longer legal.');
      }
      _applyUserMove(move);
      notifyListeners();
      await _playOpponentReplies();
      if (_disposed) return hint;
      _completePuzzle();
    } else {
      notifyListeners();
    }
    return hint;
  }

  void skipPuzzle() {
    if (_completed || isSessionComplete) return;
    _skipped = true;
    _completed = true;
    _results.add(
      PuzzleResult(
        puzzleId: _currentPuzzle.id,
        isBoss: _currentPuzzle.isBoss,
        stars: 0,
        solved: false,
        mistakes: _mistakes,
        hints: _hintLevel,
      ),
    );
    _resolvedPuzzleIds.add(_currentPuzzle.id);
    notifyListeners();
  }

  void nextPuzzle() {
    if (!_completed || isSessionComplete) return;
    _puzzleIndex++;
    if (!isSessionComplete) _loadPuzzle();
    notifyListeners();
  }

  void restartPuzzle() {
    if (_completed || isSessionComplete || _isReplying) return;
    _loadPuzzle(preserveCounters: true);
    notifyListeners();
  }

  bool wasResolved(String puzzleId) => _resolvedPuzzleIds.contains(puzzleId);

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _loadPuzzle({bool preserveCounters = false}) {
    _currentPuzzle = puzzles[_puzzleIndex];
    _position = Chess.fromSetup(Setup.parseFen(_currentPuzzle.startFen));
    _solutionIndex = 0;
    _lastMove = _currentPuzzle.initialForcedMove;
    _transitionFromFen = _currentPuzzle.rawFen;
    _completed = false;
    _skipped = false;
    if (!preserveCounters) {
      _mistakes = 0;
      _hintLevel = 0;
      _revealed = false;
    }
  }

  void _applyUserMove(Move move) {
    _transitionFromFen = _position.fen;
    _position = _position.makeSan(move).$1;
    _lastMove = move.uci;
    _solutionIndex++;
  }

  Future<void> _playOpponentReplies() async {
    while (_solutionIndex < _currentPuzzle.solutionMoves.length &&
        _solutionIndex.isOdd) {
      _isReplying = true;
      await Future<void>.delayed(const Duration(milliseconds: 320));
      if (_disposed) return;
      final encodedMove = _currentPuzzle.solutionMoves[_solutionIndex];
      final move = Move.parse(encodedMove);
      if (move == null || !_position.isLegal(move)) {
        throw StateError('The saved opponent reply $encodedMove is illegal.');
      }
      _transitionFromFen = _position.fen;
      _position = _position.makeSan(move).$1;
      _lastMove = move.uci;
      _solutionIndex++;
      _isReplying = false;
      notifyListeners();
    }
  }

  void _completePuzzle() {
    _completed = true;
    final stars =
        _revealed
            ? 1
            : _mistakes == 0 && _hintLevel == 0
            ? 3
            : 2;
    _results.add(
      PuzzleResult(
        puzzleId: _currentPuzzle.id,
        isBoss: _currentPuzzle.isBoss,
        stars: stars,
        solved: true,
        mistakes: _mistakes,
        hints: _hintLevel,
      ),
    );
    _resolvedPuzzleIds.add(_currentPuzzle.id);
    notifyListeners();
  }

  String _conceptHint() {
    if (stage.themeIds.isEmpty) {
      return 'Compare checks, captures, and threats before choosing a move.';
    }
    final theme =
        _currentPuzzle.themeIds.isEmpty ? '' : _currentPuzzle.themeIds.first;
    return switch (theme) {
      'mateIn1' ||
      'mateIn2' ||
      'backRankMate' ||
      'discoveredCheck' => 'Start with checks and the king’s escape squares.',
      'hangingPiece' ||
      'fork' ||
      'pin' ||
      'skewer' => 'Scan for loose pieces and overloaded defenders.',
      'promotion' || 'underPromotion' => 'Calculate every promotion choice.',
      'defensiveMove' ||
      'equality' => 'Find the opponent’s threat before planning an attack.',
      _ =>
        'Look for the opponent’s most important threat and your forcing replies.',
    };
  }
}

class PuzzleResult {
  const PuzzleResult({
    required this.puzzleId,
    required this.isBoss,
    required this.stars,
    required this.solved,
    required this.mistakes,
    required this.hints,
  });

  final String puzzleId;
  final bool isBoss;
  final int stars;
  final bool solved;
  final int mistakes;
  final int hints;
}
