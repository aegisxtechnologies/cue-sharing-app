import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/cue_icons.dart';
import '../../../core/widgets/async_scaffold.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/cue_card.dart';
import '../../../core/widgets/cue_pill.dart';
import '../../../core/widgets/cue_toast.dart';
import '../../../core/widgets/list_widgets.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../data/providers.dart';
import '../providers/clubs_providers.dart';
import '../widgets/overlapped_avatars.dart';

/// 37 Club detail.
class ClubDetailScreen extends ConsumerWidget {
  const ClubDetailScreen({required this.clubId, super.key});

  final String clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(clubViewProvider(clubId));

    return AsyncScaffold<ClubView>(
      title: 'Club',
      value: view,
      onRetry: () => ref.invalidate(clubViewProvider(clubId)),
      builder: (v) {
        final c = v.club;
        return ScreenScaffold(
          title: 'Club',
          footer: [
            CueButton(
              label: 'Challenge here',
              kind: CueButtonKind.outline,
              onPressed: () {
                ref.read(challengeDraftProvider.notifier).setClub(c.id);
                context.push(Routes.newChallenge1);
              },
            ),
            CueButton(
              label: c.joined ? 'Leave club' : 'Join club',
              kind: c.joined ? CueButtonKind.outline : CueButtonKind.primary,
              onPressed: () async {
                final after = await ref
                    .read(clubsActionsProvider)
                    .toggleJoin(c.id);
                showCueToast(
                  after.joined ? 'You joined ${c.name}' : 'You left ${c.name}',
                );
              },
            ),
          ],
          children: [
            CueCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: AppColors.surface2,
                          borderRadius: BorderRadius.circular(AppRadii.medium),
                        ),
                        child: const Icon(
                          CueIcons.club,
                          size: 28,
                          color: AppColors.green,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TitleBlock(
                          c.name,
                          titleStyle: AppText.title,
                          lines: ['${c.area}, ${c.city}'],
                        ),
                      ),
                      if (c.joined)
                        const CuePill('Joined', tone: PillTone.green),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    c.about,
                    style: AppText.large.copyWith(color: AppColors.body),
                  ),
                ],
              ),
            ),
            StatStrip(
              items: [
                StatItem('Tables', '${c.tables}'),
                StatItem('Members', '${v.memberCount}'),
                StatItem('Open', c.hours, small: true),
              ],
            ),
            if (v.people.isNotEmpty)
              CueCard(
                onTap: () => context.push(Routes.clubMembers(c.id)),
                child: Row(
                  children: [
                    OverlappedAvatars(people: v.people),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${v.people.length} '
                        '${v.people.length == 1 ? 'friend plays' : 'friends play'}'
                        ' here',
                        style: AppText.bodyStrong,
                      ),
                    ),
                    const Icon(
                      CueIcons.chevron,
                      size: 18,
                      color: AppColors.muted,
                    ),
                  ],
                ),
              ),
            CueListRow(
              leadingIcon: CueIcons.users,
              title: 'Members',
              subtitle: 'See who plays here',
              onTap: () => context.push(Routes.clubMembers(c.id)),
            ),
          ],
        );
      },
    );
  }
}
