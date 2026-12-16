import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/cue_sheet.dart';
import '../providers/profile_providers.dart';

/// 50 Sign out of CueUp?
Future<void> showSignOutSheet(BuildContext context) {
  final container = ProviderScope.containerOf(context);
  final router = GoRouter.of(context);

  return showCueSheet<void>(
    context,
    builder: (sheetContext) => [
      const Text('Sign out of CueUp?', style: AppText.title),
      const Text(
        'Your matches and rating stay saved. Sign in again with your mobile '
        'number.',
        style: AppText.bodyMuted,
      ),
      Row(
        children: [
          Expanded(
            child: CueButton(
              label: 'Stay signed in',
              kind: CueButtonKind.outline,
              onPressed: () => Navigator.of(sheetContext).pop(),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: CueButton(
              label: 'Sign out',
              kind: CueButtonKind.danger,
              onPressed: () async {
                Navigator.of(sheetContext).pop();
                await container.read(profileActionsProvider).signOut();
                router.go(Routes.welcome);
              },
            ),
          ),
        ],
      ),
    ],
  );
}
