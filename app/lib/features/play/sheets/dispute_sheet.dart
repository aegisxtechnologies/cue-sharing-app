import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/cue_sheet.dart';
import '../../../core/widgets/cue_toast.dart';
import '../providers/play_providers.dart';
import '../widgets/reason_chips.dart';

/// The dispute path: the score is wrong, or the match never happened.
const List<String> kDisputeReasons = [
  'Wrong frame count',
  'We didn’t play',
  'Wrong opponent',
  'Something else',
];

/// 26 What's wrong with the score?
Future<void> showDisputeSheet(BuildContext context, {required String matchId}) {
  final container = ProviderScope.containerOf(context);
  final router = GoRouter.of(context);
  String? reason;

  return showCueSheet<void>(
    context,
    builder: (sheetContext) => [
      const Text('What’s wrong with the score?', style: AppText.title),
      ReasonChips(reasons: kDisputeReasons, onChanged: (r) => reason = r),
      Row(
        children: [
          Expanded(
            child: CueButton(
              label: 'Back',
              kind: CueButtonKind.outline,
              onPressed: () => Navigator.of(sheetContext).pop(),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: CueButton(
              label: 'Send dispute',
              kind: CueButtonKind.danger,
              onPressed: () async {
                Navigator.of(sheetContext).pop();
                await container
                    .read(playActionsProvider)
                    .dispute(matchId, reason: reason);
                router.go(Routes.play);
                showCueToast(
                  'Dispute sent. Both of you can re-enter the score.',
                );
              },
            ),
          ),
        ],
      ),
    ],
  );
}
