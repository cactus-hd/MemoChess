import 'package:flutter/material.dart';

import 'core/app_theme.dart';
import 'models/coach.dart';
import 'screens/coach_selection_screen.dart';
import 'screens/home_screen.dart';

class ChessMemoApp extends StatelessWidget {
  const ChessMemoApp({super.key, this.initialCoachId});

  final String? initialCoachId;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ChessMemo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: _RootGate(initialCoachId: initialCoachId),
    );
  }
}

/// Keeps the first-run coach flow inside the initial route. Rebuilding
/// MaterialApp.home alone does not replace a route already created by Navigator.
class _RootGate extends StatefulWidget {
  const _RootGate({required this.initialCoachId});

  final String? initialCoachId;

  @override
  State<_RootGate> createState() => _RootGateState();
}

class _RootGateState extends State<_RootGate> {
  late Coach? _coach = Coach.byId(widget.initialCoachId);

  void _setCoach(Coach coach) => setState(() => _coach = coach);

  @override
  Widget build(BuildContext context) {
    final coach = _coach;
    if (coach == null) {
      return CoachSelectionScreen(
        popOnSelection: false,
        onCoachSelected: _setCoach,
      );
    }
    return HomeScreen(
      coach: coach,
      onCoachChanged: _setCoach,
    );
  }
}
