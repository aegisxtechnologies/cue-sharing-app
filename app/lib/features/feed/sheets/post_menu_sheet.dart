import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/cue_icons.dart';
import '../../../core/widgets/cue_sheet.dart';
import '../../../core/widgets/cue_toast.dart';
import '../../../core/widgets/list_widgets.dart';
import '../../../core/widgets/report_sheet.dart';
import '../../../data/models/person.dart';
import '../../../data/models/post.dart';
import '../providers/feed_providers.dart';

/// 12 Post options for someone else's post: hide, report, block.
Future<void> showPostMenuSheet(
  BuildContext context, {
  required Post post,
  required Person author,
}) {
  final container = ProviderScope.containerOf(context);
  final router = GoRouter.of(context);

  return showCueSheet<void>(
    context,
    builder: (sheetContext) => [
      Column(
        children: [
          CueListRow(
            leadingIcon: CueIcons.eye,
            title: 'Hide this post',
            subtitle: 'See fewer posts like this',
            showChevron: false,
            onTap: () async {
              Navigator.of(sheetContext).pop();
              await container.read(feedActionsProvider).hidePost(post.id);
              showCueToast('Post hidden');
            },
          ),
          CueListRow(
            leadingIcon: CueIcons.flag,
            title: 'Report post',
            subtitle: 'Spam, abuse or fake scores',
            showChevron: false,
            onTap: () {
              Navigator.of(sheetContext).pop();
              showReportSheet(context, targetId: post.id);
            },
          ),
          CueListRow(
            leadingIcon: CueIcons.block,
            title: 'Block ${author.firstName}',
            subtitle: 'They won’t see you or be able to challenge you',
            showChevron: false,
            onTap: () async {
              Navigator.of(sheetContext).pop();
              await container.read(feedActionsProvider).blockPerson(author.id);
              router.go(Routes.feed);
              showCueToast('Blocked. You won’t see them any more.');
            },
          ),
        ],
      ),
    ],
  );
}
