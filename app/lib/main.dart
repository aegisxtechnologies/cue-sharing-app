import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/firebase/firebase_bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Sample data by default. `--dart-define=USE_FIREBASE=true` switches every
  // repository to Firebase (see firebase_bootstrap.dart).
  await initFirebase();
  runApp(const ProviderScope(child: CueUpApp()));
}
