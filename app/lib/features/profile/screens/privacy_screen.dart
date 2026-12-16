import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/cue_icons.dart';
import '../../../core/widgets/async_scaffold.dart';
import '../../../core/widgets/cue_chips.dart';
import '../../../core/widgets/list_widgets.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../data/models/app_notification.dart';
import '../../../data/models/person.dart';
import '../../../data/providers.dart';
import '../providers/profile_providers.dart';

/// 47 Privacy.
class PrivacyScreen extends ConsumerWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AsyncScaffold<(ChallengeAudience, List<Person>)>(
      title: 'Privacy',
      value: zip2(
        ref.watch(challengeAudienceProvider),
        ref.watch(blockedProvider),
      ),
      onRetry: () => ref.invalidate(challengeAudienceProvider),
      builder: (data) {
        final (audience, blocked) = data;
        return ScreenScaffold(
          title: 'Privacy',
          children: [
            LabeledChipGroup<ChallengeAudience>(
              label: 'Who can challenge you',
              options: const [
                ChipOption(ChallengeAudience.friends, 'Friends only'),
                ChipOption(ChallengeAudience.anyone, 'Anyone'),
              ],
              selected: audience,
              onSelected: (a) =>
                  ref.read(profileActionsProvider).setAudience(a),
            ),
            Text(
              audience == ChallengeAudience.friends
                  ? 'Only your friends can send you a challenge.'
                  : 'Anyone on CueUp can send you a challenge. You can still '
                        'decline or block.',
              style: AppText.bodyMuted,
            ),
            CueListRow(
              leadingIcon: CueIcons.block,
              title: 'Blocked people',
              subtitle: '${blocked.length} blocked',
              onTap: () => context.push(Routes.blocked),
            ),
          ],
        );
      },
    );
  }
}
