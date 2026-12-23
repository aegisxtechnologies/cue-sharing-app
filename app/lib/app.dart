import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/cue_toast.dart';
import 'data/firebase/firebase_bootstrap.dart' show kUseFirebase;
import 'data/providers.dart';

/// The root widget. One dark theme, one router.
class CueUpApp extends ConsumerWidget {
  const CueUpApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LiveRefresh(
      child: MaterialApp.router(
        title: 'CueUp',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        themeMode: ThemeMode.dark,
        scaffoldMessengerKey: scaffoldMessengerKey,
        routerConfig: ref.watch(routerProvider),
      ),
    );
  }
}

/// Keeps what the player sees up to date with what other players do.
///
/// The app reads data once and re-reads it after the player's own actions.
/// Another player's friend request, challenge or result would otherwise only
/// show after a restart. So data is read again:
///  - when the app comes back to the foreground,
///  - when the player moves to another screen or tab,
///  - every [period] while the app is open (requests, challenges, results and
///    notifications only; Firebase only).
///
/// Riverpod only fetches again what is on screen, so this stays cheap.
class LiveRefresh extends ConsumerStatefulWidget {
  const LiveRefresh({required this.child, super.key});

  final Widget child;

  static const Duration period = Duration(seconds: 30);

  /// Moving quickly between screens should not read everything each time.
  static const Duration _minGap = Duration(seconds: 3);

  @override
  ConsumerState<LiveRefresh> createState() => _LiveRefreshState();
}

class _LiveRefreshState extends ConsumerState<LiveRefresh>
    with WidgetsBindingObserver {
  Timer? _timer;
  DateTime _last = DateTime.fromMillisecondsSinceEpoch(0);
  late final RouterDelegate<Object> _delegate;
  StreamSubscription<String>? _pushes;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _delegate = ref.read(routerProvider).routerDelegate;
    _delegate.addListener(_onNavigate);
    _startTimer();
    // Push notifications: a push that arrives while the app is open shows as
    // a toast and refreshes what it is about.
    final push = ref.read(pushRepositoryProvider)..start();
    _pushes = push.foregroundMessages.listen((text) {
      showCueToast(text);
      if (mounted) ref.refreshChangedByOthers();
    });
  }

  @override
  void dispose() {
    _pushes?.cancel();
    _timer?.cancel();
    _delegate.removeListener(_onNavigate);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Sample data never changes behind the player's back, and a periodic timer
  // would keep widget tests from finishing.
  void _startTimer() {
    if (!kUseFirebase) return;
    _timer?.cancel();
    _timer = Timer.periodic(LiveRefresh.period, (_) {
      if (mounted) ref.refreshChangedByOthers();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshAll(force: true);
      _startTimer();
    } else if (state == AppLifecycleState.paused) {
      _timer?.cancel();
    }
  }

  void _onNavigate() => _refreshAll();

  void _refreshAll({bool force = false}) {
    final now = DateTime.now();
    if (!force && now.difference(_last) < LiveRefresh._minGap) return;
    _last = now;
    // The router tells us mid-navigation. Wait for it to finish first.
    scheduleMicrotask(() {
      if (mounted) ref.refreshAllData();
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
