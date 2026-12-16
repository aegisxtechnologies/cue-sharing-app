import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/cue_sheet.dart';
import '../providers/profile_providers.dart';

/// 51 Delete your account?
Future<void> showDeleteSheet(BuildContext context) {
  final container = ProviderScope.containerOf(context);
  final router = GoRouter.of(context);

  return showCueSheet<void>(
    context,
    builder: (sheetContext) => [
      const Text('Delete your account?', style: AppText.title),
      const Text(
        'This removes your profile, rating, posts and match history. Your '
        'opponents keep their own records. You can’t undo this.',
        style: AppText.bodyMuted,
      ),
      Row(
        children: [
          Expanded(
            child: CueButton(
              label: 'Keep my account',
              kind: CueButtonKind.outline,
              onPressed: () => Navigator.of(sheetContext).pop(),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: CueButton(
              label: 'Delete account',
              kind: CueButtonKind.danger,
              onPressed: () async {
                Navigator.of(sheetContext).pop();
                await container.read(profileActionsProvider).deleteAccount();
                router.go(Routes.welcome);
              },
            ),
          ),
        ],
      ),
    ],
  );
}
