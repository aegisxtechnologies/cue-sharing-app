import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Phase 1 runs on the in-memory sample data. Firebase is wired in at the
  // end, behind the same repository interfaces.
  runApp(const ProviderScope(child: CueUpApp()));
}
