import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/async_scaffold.dart';
import '../../../core/widgets/avatar.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/cue_toast.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../data/models/person.dart';
import '../../../data/providers.dart';
import '../providers/profile_providers.dart';

/// 48 Blocked people.
class BlockedScreen extends ConsumerWidget {
  const BlockedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AsyncScaffold<List<Person>>(
      title: 'Blocked people',
      value: ref.watch(blockedProvider),
      onRetry: () => ref.invalidate(blockedProvider),
      builder: (list) => ScreenScaffold(
        title: 'Blocked people',
        gap: 0,
        children: [
          if (list.isEmpty)
            const EmptyState(
              title: 'No one is blocked',
              message:
                  'People you block can’t see your profile or challenge '
                  'you.',
            )
          else
            for (final p in list)
              Container(
                constraints: const BoxConstraints(minHeight: 64),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: AppColors.line)),
                ),
                child: Row(
                  children: [
                    Avatar.person(p),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.name, style: AppText.largeStrong),
                          Text('@${p.handle}', style: AppText.bodyMuted),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    CueButton(
                      label: 'Unblock',
                      kind: CueButtonKind.outline,
                      small: true,
                      semanticLabel: 'Unblock ${p.name}',
                      onPressed: () async {
                        await ref.read(profileActionsProvider).unblock(p.id);
                        showCueToast('Unblocked');
                      },
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
