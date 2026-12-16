import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/cue_sheet.dart';
import '../../../core/widgets/cue_toast.dart';
import '../providers/play_providers.dart';

/// 22 Cancel this match?
Future<void> showCancelSheet(
  BuildContext context, {
  required String challengeId,
}) {
  final container = ProviderScope.containerOf(context);
  final router = GoRouter.of(context);

  return showCueSheet<void>(
    context,
    builder: (sheetContext) => [
      const Text('Cancel this match?', style: AppText.title),
      const Text(
        'We’ll tell your opponent. You can always challenge again.',
        style: AppText.bodyMuted,
      ),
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
              label: 'Cancel match',
              kind: CueButtonKind.danger,
              onPressed: () async {
                Navigator.of(sheetContext).pop();
                await container.read(playActionsProvider).cancel(challengeId);
                router.go(Routes.play);
                showCueToast('Match cancelled');
              },
            ),
          ),
        ],
      ),
    ],
  );
}
