import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/cue_icons.dart';
import '../../../core/widgets/async_scaffold.dart';
import '../../../core/widgets/avatar.dart';
import '../../../core/widgets/cue_card.dart';
import '../../../core/widgets/cue_pill.dart';
import '../../../core/widgets/list_widgets.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../data/models/pro_player.dart';
import '../providers/pros_providers.dart';

/// The text that must stay on the Pros screen. These profiles come from news
/// reports. This is not an official PBSA ranking.
const String kProsDisclaimer =
    'This is not an official PBSA ranking. Profiles come from news reports. '
    'Follow a player to see them in your feed.';

/// 40 Pakistan pros.
class ProsScreen extends ConsumerWidget {
  const ProsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(prosViewProvider);
    const header = CueTabHeader(
      title: 'Pakistan pros',
      subtitle: 'Names in the news, Jan 2026',
    );

    return AsyncScaffold<ProsView>(
      value: view,
      header: header,
      onRetry: () => ref.invalidate(prosViewProvider),
      builder: (v) => ScreenScaffold(
        header: header,
        children: [
          const CueCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(CueIcons.info, size: 20, color: AppColors.muted),
                SizedBox(width: 12),
                Expanded(child: Text(kProsDisclaimer, style: AppText.caption)),
              ],
            ),
          ),
          for (final p in v.pros)
            _ProCard(pro: p, following: v.followed.contains(p.id)),
        ],
      ),
    );
  }
}

class _ProCard extends StatelessWidget {
  const _ProCard({required this.pro, required this.following});

  final ProPlayer pro;
  final bool following;

  @override
  Widget build(BuildContext context) {
    return CueCard(
      onTap: () => context.push(Routes.proDetail(pro.id)),
      child: Row(
        children: [
          Avatar.pro(pro, size: 48),
          const SizedBox(width: 12),
          Expanded(
            child: TitleBlock(
              pro.name,
              lines: [pro.tag, if (pro.city.isNotEmpty) pro.city],
              firstLineColor: AppColors.body,
            ),
          ),
          const SizedBox(width: 12),
          if (following)
            const CuePill('Following', tone: PillTone.green)
          else
            const Icon(CueIcons.chevron, size: 18, color: AppColors.muted),
        ],
      ),
    );
  }
}
