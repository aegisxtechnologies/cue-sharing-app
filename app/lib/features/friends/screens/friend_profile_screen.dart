import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/cue_icons.dart';
import '../../../core/widgets/async_scaffold.dart';
import '../../../core/widgets/avatar.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/list_widgets.dart';
import '../../../core/widgets/match_row.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../data/providers.dart';
import '../providers/friends_providers.dart';
import '../sheets/user_menu_sheet.dart';

/// 33 Friend profile.
class FriendProfileScreen extends ConsumerWidget {
  const FriendProfileScreen({required this.personId, super.key});

  final String personId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(friendProfileViewProvider(personId));

    return AsyncScaffold<FriendProfileView>(
      title: 'Friend',
      value: view,
      onRetry: () => ref.invalidate(friendProfileViewProvider(personId)),
      builder: (v) {
        final f = v.friend;
        return ScreenScaffold(
          title: f.firstName,
          actions: [
            CueIconButton(
              icon: CueIcons.more,
              semanticLabel: 'More options',
              onPressed: () => showUserMenuSheet(context, person: f),
            ),
          ],
          footer: [
            CueButton(
              label: 'Challenge ${f.firstName}',
              icon: CueIcons.bolt,
              onPressed: () {
                ref.read(challengeDraftProvider.notifier).startWith(f.id);
                context.push(Routes.newChallenge2);
              },
            ),
          ],
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 4, 0, 8),
              child: Column(
                children: [
                  Avatar.person(f, size: 80),
                  const SizedBox(height: 6),
                  Semantics(
                    header: true,
                    child: Text(f.name, style: AppText.title),
                  ),
                  const SizedBox(height: 6),
                  Text('@${f.handle}, ${f.city}', style: AppText.bodyMuted),
                ],
              ),
            ),
            StatStrip(
              items: [
                StatItem('Rating', '${f.rating}'),
                StatItem(
                  'You vs ${f.firstName}',
                  '${v.headToHead.won}–${v.headToHead.lost}',
                ),
              ],
            ),
            if (v.matches.isNotEmpty) ...[
              const SectionHeader('Your matches'),
              for (final m in v.matches)
                MatchRow(
                  match: m,
                  onTap: () => context.push(Routes.matchDetail(m.id)),
                ),
            ] else
              const Text(
                'You haven’t played yet. Send a challenge.',
                style: AppText.caption,
              ),
          ],
        );
      },
    );
  }
}
