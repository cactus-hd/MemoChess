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