$ErrorActionPreference = 'Stop'
$root = (Get-Location).Path

$required = @(
    'pubspec.yaml',
    'lib\app.dart',
    'lib\screens\review_screen.dart',
    'lib\services\coach_commentary.dart',
    'lib\widgets\chess_board.dart'
)
foreach ($item in $required) {
    if (-not (Test-Path (Join-Path $root $item))) {
        throw "Run this script from the ChessMemo project root. Missing: $item"
    }
}

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$reviewPath = Join-Path $root 'lib\screens\review_screen.dart'
$review = [System.IO.File]::ReadAllText($reviewPath)
$review = $review.Replace("    final game = widget.game;`r`n", '')
$review = $review.Replace("    final game = widget.game;`n", '')
$review = $review.Replace('(_, __, ___)', '(_, _, _)')
$review = $review.Replace('(_, __)', '(_, _)')
[System.IO.File]::WriteAllText($reviewPath, $review, $utf8NoBom)

$coachPath = Join-Path $root 'lib\services\coach_commentary.dart'
$coach = [System.IO.File]::ReadAllText($coachPath)
$coach = $coach.Replace('${critical}', '$critical')
[System.IO.File]::WriteAllText($coachPath, $coach, $utf8NoBom)

$boardPath = Join-Path $root 'lib\widgets\chess_board.dart'
$board = [System.IO.File]::ReadAllText($boardPath)
$board = $board.Replace('(_, __, ___)', '(_, _, _)')
[System.IO.File]::WriteAllText($boardPath, $board, $utf8NoBom)

$testDir = Join-Path $root 'test'
if (-not (Test-Path $testDir)) {
    New-Item -ItemType Directory -Path $testDir | Out-Null
}
$widgetTest = @'
import 'package:flutter_test/flutter_test.dart';
import 'package:chessmemo/app.dart';

void main() {
  testWidgets('ChessMemo builds when a coach is already selected', (tester) async {
    await tester.pumpWidget(const ChessMemoApp(initialCoachId: 'bob'));
    await tester.pump();

    expect(find.byType(ChessMemoApp), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
'@
[System.IO.File]::WriteAllText((Join-Path $testDir 'widget_test.dart'), $widgetTest, $utf8NoBom)

Write-Host ''
Write-Host 'ChessMemo lint and widget-test fixes have been applied.' -ForegroundColor Green
Write-Host 'Run these next:' -ForegroundColor Cyan
Write-Host '  flutter analyze'
Write-Host '  flutter test'
