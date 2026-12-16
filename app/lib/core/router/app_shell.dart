import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../theme/app_colors.dart';
import '../theme/cue_icons.dart';

/// The frame around the five tabs: Feed, Play, Clubs, Pros, Profile. A
/// Material 3 navigation bar with a pill indicator. Play shows a coral count
/// when a challenge or a result is waiting for the player.
class AppShell extends ConsumerWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final waiting = ref.watch(playBadgeCountProvider).value ?? 0;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) => navigationShell.goBranch(
          index,
          // Tapping the tab you are on returns to the top of that tab.
          initialLocation: index == navigationShell.currentIndex,
        ),
        destinations: [
          const NavigationDestination(icon: Icon(CueIcons.home), label: 'Feed'),
          NavigationDestination(
            icon: _PlayIcon(count: waiting),
            label: 'Play',
          ),
          const NavigationDestination(
            icon: Icon(CueIcons.club),
            label: 'Clubs',
          ),
          const NavigationDestination(
            icon: Icon(CueIcons.trophy),
            label: 'Pros',
          ),
          const NavigationDestination(
            icon: Icon(CueIcons.user),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _PlayIcon extends StatelessWidget {
  const _PlayIcon({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    const icon = Icon(CueIcons.ball);
    if (count == 0) return icon;

    return Badge(
      label: Text('$count'),
      backgroundColor: AppColors.coral,
      textColor: AppColors.bg,
      child: icon,
    );
  }
}
