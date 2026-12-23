import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/cue_toast.dart';
import 'data/firebase/firebase_bootstrap.dart' show kUseFirebase;
import 'data/models/app_notification.dart';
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

/// Keeps what the player sees up to date with what other players do, while
/// reading as little as possible.
///
/// The app reads data once and re-reads it after the player's own actions.
/// What other players do arrives like this:
///  - a challenge, a result, a friend request or a Shabash comes with a
///    notification. The app listens to the newest notification only and
///    re-reads just what that kind of notification can change;
///  - an accepted challenge has no notification, so open challenges (a small
///    query) are read again every [period] while the app is open;
///  - everything on screen is read again when the player comes back to the
///    app after [awayLongEnough] or more;
///  - the feed also reads again when the player pulls it down.
///
/// Moving between screens reads nothing new: Riverpod keeps what was read.
class LiveRefresh extends ConsumerStatefulWidget {
  const LiveRefresh({required this.child, super.key});

  final Widget child;

  static const Duration period = Duration(seconds: 60);

  /// Switching to another app for a moment (to pick a photo, or to answer a
  /// message) should not read everything again.
  static const Duration awayLongEnough = Duration(seconds: 30);

  @override
  ConsumerState<LiveRefresh> createState() => _LiveRefreshState();
}

class _LiveRefreshState extends ConsumerState<LiveRefresh>
    with WidgetsBindingObserver {
  Timer? _timer;
  DateTime? _pausedAt;
  StreamSubscription<String>? _pushes;
  StreamSubscription<NotificationKind>? _notifications;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startTimer();
    _notifications = ref
        .read(profileRepositoryProvider)
        .newNotifications()
        .listen((kind) {
          if (mounted) ref.refreshAfter(kind);
        });
    // Push notifications: a push that arrives while the app is open shows as
    // a toast. The notification listener above reads what it is about.
    final push = ref.read(pushRepositoryProvider)..start();
    _pushes = push.foregroundMessages.listen(showCueToast);
  }

  @override
  void dispose() {
    _notifications?.cancel();
    _pushes?.cancel();
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Sample data never changes behind the player's back, and a periodic timer
  // would keep widget tests from finishing.
  void _startTimer() {
    if (!kUseFirebase) return;
    _timer?.cancel();
    _timer = Timer.periodic(LiveRefresh.period, (_) {
      if (mounted) ref.invalidate(challengesProvider);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final away = _pausedAt == null
          ? Duration.zero
          : DateTime.now().difference(_pausedAt!);
      _pausedAt = null;
      if (away >= LiveRefresh.awayLongEnough) ref.refreshAllData();
      _startTimer();
    } else if (state == AppLifecycleState.paused) {
      _pausedAt ??= DateTime.now();
      _timer?.cancel();
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
