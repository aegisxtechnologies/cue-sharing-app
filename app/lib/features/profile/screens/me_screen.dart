import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/cue_icons.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/async_scaffold.dart';
import '../../../core/widgets/avatar.dart';
import '../../../core/widgets/cue_card.dart';
import '../../../core/widgets/cue_pill.dart';
import '../../../core/widgets/list_widgets.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../data/models/person.dart';
import '../providers/profile_providers.dart';

/// 42 Profile. The fifth tab.
class MeScreen extends ConsumerWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(profileViewProvider);

    return AsyncScaffold<ProfileView>(
      header: const CueTabHeader(title: 'Profile'),
      value: view,
      onRetry: () => ref.invalidate(profileViewProvider),
      builder: (data) {
        final me = data.me;
        final stats = data.stats;
        return ScreenScaffold(
          header: CueTabHeader(
            title: 'Profile',
            actions: [
              CueIconButton(
                icon: CueIcons.sliders,
                semanticLabel: 'Settings',
                onPressed: () => context.push(Routes.settings),
              ),
            ],
          ),
          children: [
            CueCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Avatar.person(me, size: 56),
                  const SizedBox(width: 14),
                  Expanded(
                    child: TitleBlock(
                      me.name,
                      titleStyle: AppText.title,
                      lines: [
                        '@${me.handle}, ${me.city}',
                        RatingTier.forRating(me.rating).label,
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  CuePill('Rating ${me.rating}', tone: PillTone.green),
                ],
              ),
            ),
            StatStrip(
              items: [
                StatItem('Played', '${stats.played}'),
                StatItem('Won', '${stats.won}'),
                StatItem('Best break', '${stats.bestBreak}'),
              ],
            ),
            Column(
              children: [
                CueListRow(
                  leadingIcon: CueIcons.edit,
                  title: 'Edit profile',
                  subtitle: 'Name, username and city',
                  onTap: () => context.push(Routes.editProfile),
                ),
                CueListRow(
                  leadingIcon: CueIcons.users,
                  title: 'Friends',
                  subtitle: plural(data.friendCount, 'friend'),
                  onTap: () => context.push(Routes.friends),
                ),
                CueListRow(
                  leadingIcon: CueIcons.ball,
                  title: 'Matches',
                  subtitle: 'Every frame you’ve logged',
                  onTap: () => context.push(Routes.matches),
                ),
                CueListRow(
                  leadingIcon: CueIcons.trophy,
                  title: 'Friends leaderboard',
                  subtitle: 'Where you rank',
                  onTap: () => context.push(Routes.leaderboard),
                ),
                CueListRow(
                  leadingIcon: CueIcons.club,
                  title: 'My clubs',
                  subtitle: data.clubsSubtitle,
                  onTap: () => context.go(Routes.clubs),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
