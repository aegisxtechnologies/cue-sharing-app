import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/cue_sheet.dart';
import '../../../core/widgets/cue_toast.dart';
import '../../../data/models/person.dart';
import '../providers/play_providers.dart';
import '../widgets/reason_chips.dart';

/// The reasons a player can give for declining. Same list as the rules.
const List<String> kDeclineReasons = [
  'Busy this week',
  'Not this format',
  'Another time',
];

/// 20 Decline this challenge?
Future<void> showDeclineSheet(
  BuildContext context, {
  required String challengeId,
  required Person opponent,
}) {
  final container = ProviderScope.containerOf(context);
  final router = GoRouter.of(context);
  String? reason;

  return showCueSheet<void>(
    context,
    builder: (sheetContext) => [
      const Text('Decline this challenge?', style: AppText.title),
      Text(
        'Tell ${opponent.firstName} why, or just decline.',
        style: AppText.bodyMuted,
      ),
      ReasonChips(reasons: kDeclineReasons, onChanged: (r) => reason = r),
      Row(
        children: [
          Expanded(
            child: CueButton(
              label: 'Keep it',
              kind: CueButtonKind.outline,
              onPressed: () => Navigator.of(sheetContext).pop(),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: CueButton(
              label: 'Decline',
              kind: CueButtonKind.danger,
              onPressed: () async {
                Navigator.of(sheetContext).pop();
                await container
                    .read(playActionsProvider)
                    .decline(challengeId, reason: reason);
                router.go(Routes.play);
                showCueToast('Challenge declined');
              },
            ),
          ),
        ],
      ),
    ],
  );
}
