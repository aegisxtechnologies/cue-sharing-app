import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/cue_icons.dart';
import '../../../core/widgets/async_scaffold.dart';
import '../../../core/widgets/cue_card.dart';
import '../../../core/widgets/cue_chips.dart';
import '../../../core/widgets/cue_pill.dart';
import '../../../core/widgets/cue_text_field.dart';
import '../../../core/widgets/list_widgets.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../data/models/club.dart';
import '../../../data/providers.dart';
import '../providers/clubs_providers.dart';

/// 36 Clubs. Find a table near you.
class ClubsScreen extends ConsumerWidget {
  const ClubsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clubs = ref.watch(visibleClubsProvider);
    final city = ref.watch(clubCityFilterProvider);

    final header = CueTabHeader(
      title: 'Clubs',
      subtitle: 'Find a table near you',
      actions: [
        CueIconButton(
          icon: CueIcons.plus,
          semanticLabel: 'Suggest a club',
          onPressed: () => context.push(Routes.suggestClub),
        ),
      ],
    );

    return AsyncScaffold<List<Club>>(
      value: clubs,
      header: header,
      onRetry: () => ref.invalidate(clubsProvider),
      builder: (list) => ScreenScaffold(
        header: header,
        children: [
          CueTextField(
            icon: CueIcons.search,
            hintText: 'Search clubs',
            semanticLabel: 'Search clubs',
            onChanged: (v) => ref.read(clubSearchProvider.notifier).set(v),
          ),
          // The city chips scroll sideways, bleeding to the screen edges.
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.zero,
              clipBehavior: Clip.none,
              itemCount: kClubCities.length,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (context, i) => CueChip(
                label: kClubCities[i],
                selected: city == kClubCities[i],
                onTap: () => ref
                    .read(clubCityFilterProvider.notifier)
                    .set(kClubCities[i]),
              ),
            ),
          ),
          for (final c in list) _ClubCard(club: c),
          if (list.isEmpty)
            const Text('No clubs match that.', style: AppText.caption),
        ],
      ),
    );
  }
}

class _ClubCard extends StatelessWidget {
  const _ClubCard({required this.club});

  final Club club;

  @override
  Widget build(BuildContext context) {
    return CueCard(
      onTap: () => context.push(Routes.clubDetail(club.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.surface2,
                  borderRadius: BorderRadius.circular(AppRadii.small),
                ),
                child: const Icon(
                  CueIcons.club,
                  size: 22,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TitleBlock(
                  club.name,
                  lines: ['${club.area}, ${club.city}'],
                ),
              ),
              if (club.joined)
                const CuePill('Joined', tone: PillTone.green)
              else
                const Icon(CueIcons.chevron, size: 18, color: AppColors.muted),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${club.tables} tables, open ${club.hours}, ${club.members} '
            'members',
            style: AppText.caption,
          ),
        ],
      ),
    );
  }
}
