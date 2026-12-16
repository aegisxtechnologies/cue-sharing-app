import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/cue_icons.dart';
import '../../../core/widgets/cue_sheet.dart';
import '../../../core/widgets/cue_toast.dart';
import '../../../core/widgets/list_widgets.dart';
import '../../../data/models/post.dart';
import '../providers/feed_providers.dart';

/// 13 Post options for the player's own post: delete.
Future<void> showPostMenuOwnSheet(BuildContext context, {required Post post}) {
  final container = ProviderScope.containerOf(context);

  return showCueSheet<void>(
    context,
    builder: (sheetContext) => [
      CueListRow(
        leadingIcon: CueIcons.trash,
        title: 'Delete post',
        subtitle: 'This can’t be undone',
        showChevron: false,
        onTap: () async {
          Navigator.of(sheetContext).pop();
          await container.read(feedActionsProvider).deletePost(post.id);
          showCueToast('Post deleted');
        },
      ),
    ],
  );
}
