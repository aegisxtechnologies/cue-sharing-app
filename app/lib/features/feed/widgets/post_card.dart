import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/cue_icons.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/avatar.dart';
import '../../../core/widgets/cue_card.dart';
import '../../../core/widgets/list_widgets.dart';
import '../../../core/widgets/score_board.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../data/models/person.dart';
import '../../../data/models/post.dart';
import '../../../data/providers.dart';
import '../providers/feed_providers.dart';
import '../sheets/post_menu_own_sheet.dart';
import '../sheets/post_menu_sheet.dart';

/// One post in the feed. [full] is true on the post detail screen, where the
/// comment count is not a button.
class PostCard extends ConsumerWidget {
  const PostCard({required this.post, this.full = false, super.key});

  final Post post;
  final bool full;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final author = ref.watch(personProvider(post.authorId)).value;
    if (author == null) return const SkeletonList(count: 1);

    final clubName = post.clubId == null
        ? null
        : ref.watch(clubProvider(post.clubId!)).value?.name;
    final subtitle = clubName == null ? post.when : '$clubName, ${post.when}';

    return CueCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Avatar.person(author),
              const SizedBox(width: 12),
              Expanded(child: TitleBlock(author.name, lines: [subtitle])),
              Transform.translate(
                offset: const Offset(10, -4),
                child: CueIconButton(
                  icon: CueIcons.more,
                  size: 20,
                  color: AppColors.muted,
                  semanticLabel: 'More options',
                  onPressed: () => post.authorId == Person.meId
                      ? showPostMenuOwnSheet(context, post: post)
                      : showPostMenuSheet(context, post: post, author: author),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(post.text, style: AppText.large.copyWith(height: 1.45)),
          ),
          if (post.kind == PostKind.result)
            _ResultExtra(post: post, author: author),
          if (post.kind == PostKind.breakScore) _BreakExtra(post: post),
          const SizedBox(height: 6),
          _Actions(post: post, full: full),
        ],
      ),
    );
  }
}

class _ResultExtra extends ConsumerWidget {
  const _ResultExtra({required this.post, required this.author});

  final Post post;
  final Person author;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final opponent = ref.watch(personProvider(post.opponentId ?? '')).value;
    if (opponent == null) return const SizedBox.shrink();
    return Column(
      children: [
        ScoreBoard(
          left: author,
          leftScore: post.scoreMine,
          right: opponent,
          rightScore: post.scoreTheirs,
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            post.highBreak > 0
                ? '${post.format}, high break ${post.highBreak}'
                : post.format,
            textAlign: TextAlign.center,
            style: AppText.caption,
          ),
        ),
      ],
    );
  }
}

class _BreakExtra extends StatelessWidget {
  const _BreakExtra({required this.post});

  final Post post;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label:
          'Break of ${post.breakValue}. '
          '${post.breakValue >= 100 ? 'A century' : 'Nice clearance'}',
      excludeSemantics: true,
      child: CueCard(
        background: AppColors.bg,
        child: Row(
          children: [
            const SizedBox(width: 2),
            const Icon(CueIcons.flame, size: 28, color: AppColors.amber),
            const SizedBox(width: 14),
            Text(
              '${post.breakValue}',
              style: AppText.number(44, color: AppColors.amber),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: TitleBlock(
                'Break',
                titleStyle: AppText.bodyStrong,
                lines: [
                  if (post.breakValue >= 100) 'A century' else 'Nice clearance',
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Actions extends ConsumerWidget {
  const _Actions({required this.post, required this.full});

  final Post post;
  final bool full;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final comments = post.comments.length;
    return Container(
      padding: const EdgeInsets.only(top: 4),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          _ActionButton(
            icon: post.liked ? CueIcons.starFilled : CueIcons.star,
            label: 'Shabash ${post.likes}',
            semanticLabel:
                'Shabash, ${post.likes}${post.liked ? ', you gave Shabash' : ''}',
            selected: post.liked,
            onTap: () => ref.read(feedActionsProvider).toggleLike(post.id),
          ),
          const SizedBox(width: 4),
          _ActionButton(
            icon: CueIcons.chat,
            label: '$comments',
            semanticLabel: plural(comments, 'comment'),
            selected: false,
            onTap: full ? null : () => context.push(Routes.postDetail(post.id)),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.semanticLabel,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String semanticLabel;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.green : AppColors.muted;
    return Semantics(
      button: onTap != null,
      selected: selected,
      label: semanticLabel,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: AppFontSizes.body,
                    color: color,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
