import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  String? initialCoachId;
  try {
    initialCoachId = await SharedPreferencesAsync().getString('selected_coach');
  } catch (_) {
    // First launch can continue with the default coach if local storage fails.
  }
  runApp(ChessMemoApp(initialCoachId: initialCoachId));
}
