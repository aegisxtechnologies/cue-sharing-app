import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/async_scaffold.dart';
import '../../../core/widgets/avatar.dart';
import '../../../core/widgets/list_widgets.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../data/models/person.dart';
import '../providers/clubs_providers.dart';

/// 38 Club members. Friends first.
class ClubMembersScreen extends ConsumerWidget {
  const ClubMembersScreen({required this.clubId, super.key});

  final String clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(clubViewProvider(clubId));

    return AsyncScaffold<ClubView>(
      title: 'Members',
      value: view,
      onRetry: () => ref.invalidate(clubViewProvider(clubId)),
      builder: (v) => ScreenScaffold(
        title: 'Members',
        children: [
          Text(
            '${v.club.name} has ${v.club.members} members. You see friends '
            'first.',
            style: AppText.bodyMuted,
          ),
          if (v.people.isEmpty)
            const Text('No friends here yet.', style: AppText.caption)
          else
            for (final p in v.people)
              CueListRow(
                leading: Avatar.person(p, size: 44),
                boldTitle: true,
                title: p.name,
                subtitle:
                    'Rating ${p.rating}${p.relation == Relation.friend ? ', friend' : ''}',
                onTap: () => context.push(Routes.friendProfile(p.id)),
              ),
        ],
      ),
    );
  }
}
