import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/async_scaffold.dart';
import '../../../core/widgets/avatar.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/cue_text_field.dart';
import '../../../core/widgets/list_widgets.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../data/models/person.dart';
import '../../../data/models/post.dart';
import '../../../data/providers.dart';
import '../providers/feed_providers.dart';
import '../widgets/post_card.dart';

/// 11 Post and comments.
class PostDetailScreen extends ConsumerStatefulWidget {
  const PostDetailScreen({required this.postId, super.key});

  final String postId;

  @override
  ConsumerState<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends ConsumerState<PostDetailScreen> {
  final TextEditingController _comment = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _comment.text.trim();
    if (text.isEmpty) return;
    _comment.clear();
    await ref.read(feedActionsProvider).addComment(widget.postId, text);
  }

  @override
  Widget build(BuildContext context) {
    final post = ref.watch(postProvider(widget.postId));
    final comments = ref.watch(commentsProvider(widget.postId));

    return AsyncScaffold<Post>(
      title: 'Post',
      value: post,
      onRetry: () => ref.invalidate(postProvider(widget.postId)),
      builder: (post) => ScreenScaffold(
        title: 'Post',
        footerBar: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 48,
                child: CueTextField(
                  controller: _comment,
                  hintText: 'Add a comment',
                  semanticLabel: 'Comment',
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                ),
              ),
            ),
            const SizedBox(width: 10),
            CueButton(label: 'Send', small: true, onPressed: _send),
          ],
        ),
        children: [
          PostCard(post: post, full: true),
          const SectionHeader('Comments'),
          // Keeps the comments on screen while they are read again.
          ...switch (comments.value) {
            final list? when list.isEmpty => [
              const Text(
                'No comments yet. Say something.',
                style: AppText.caption,
              ),
            ],
            final list? => [for (final c in list) _CommentRow(comment: c)],
            null when comments.hasError => [
              const Text('Comments didn’t load.', style: AppText.caption),
            ],
            null => [const Center(child: CircularProgressIndicator())],
          },
        ],
      ),
    );
  }
}

class _CommentRow extends ConsumerWidget {
  const _CommentRow({required this.comment});

  final Comment comment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Person? who = ref.watch(personProvider(comment.byId)).value;
    if (who == null) return const SizedBox.shrink();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Avatar.person(who, size: 32),
        const SizedBox(width: 10),
        Expanded(
          child: Semantics(
            container: true,
            label: '${who.name} says ${comment.text}',
            excludeSemantics: true,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.line),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(who.name, style: AppText.bodyStrong),
                    Text(comment.text, style: AppText.body),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
