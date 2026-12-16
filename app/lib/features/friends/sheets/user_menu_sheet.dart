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
import '../providers/friends_providers.dart';

/// 34 User options: report, block, remove friend.
Future<void> showUserMenuSheet(BuildContext context, {required Person person}) {
  final container = ProviderScope.containerOf(context);
  final router = GoRouter.of(context);

  return showCueSheet<void>(
    context,
    builder: (sheetContext) => [
      Column(
        children: [
          CueListRow(
            leadingIcon: CueIcons.flag,
            title: 'Report ${person.firstName}',
            subtitle: 'Abuse, fake scores or spam',
            showChevron: false,
            onTap: () {
              Navigator.of(sheetContext).pop();
              showReportSheet(context, targetId: person.id);
            },
          ),
          CueListRow(
            leadingIcon: CueIcons.block,
            title: 'Block ${person.firstName}',
            subtitle: 'They can’t see you or challenge you',
            showChevron: false,
            onTap: () async {
              Navigator.of(sheetContext).pop();
              await container.read(friendsActionsProvider).block(person.id);
              router.go(Routes.feed);
              showCueToast('Blocked. You won’t see them any more.');
            },
          ),
          CueListRow(
            leadingIcon: CueIcons.users,
            title: 'Remove friend',
            subtitle: 'You can add them again later',
            showChevron: false,
            onTap: () async {
              Navigator.of(sheetContext).pop();
              await container.read(friendsActionsProvider).remove(person.id);
              router.go(Routes.friends);
              showCueToast('Removed');
            },
          ),
        ],
      ),
    ],
  );
}
