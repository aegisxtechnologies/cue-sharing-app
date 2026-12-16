import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/async_scaffold.dart';
import '../../../core/widgets/avatar.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/cue_card.dart';
import '../../../core/widgets/cue_pill.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../providers/pros_providers.dart';

/// 41 Pro profile. Always shows where the information came from.
class ProDetailScreen extends ConsumerWidget {
  const ProDetailScreen({required this.proId, super.key});

  final String proId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(proDetailViewProvider(proId));

    return AsyncScaffold<ProDetailView>(
      title: 'Pro profile',
      value: view,
      onRetry: () => ref.invalidate(proDetailViewProvider(proId)),
      builder: (v) {
        final p = v.pro;
        return ScreenScaffold(
          title: 'Pro profile',
          footer: [
            CueButton(
              label: v.following ? 'Following' : 'Follow',
              kind: v.following ? CueButtonKind.outline : CueButtonKind.primary,
              onPressed: () => ref.read(prosActionsProvider).toggleFollow(p.id),
            ),
          ],
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 4, 0, 8),
              child: Column(
                children: [
                  Avatar.pro(p, size: 80),
                  const SizedBox(height: 6),
                  Semantics(
                    header: true,
                    child: Text(p.name, style: AppText.title),
                  ),
                  const SizedBox(height: 6),
                  CuePill(p.tag, tone: PillTone.amber),
                  if (p.city.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(p.city, style: AppText.bodyMuted),
                  ],
                ],
              ),
            ),
            CueCard(
              child: Text(
                p.bio,
                style: AppText.large.copyWith(
                  color: AppColors.body,
                  height: 1.5,
                ),
              ),
            ),
            Text('Source: ${p.source}', style: AppText.caption),
          ],
        );
      },
    );
  }
}
