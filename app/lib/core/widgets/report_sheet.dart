import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../router/routes.dart';
import '../theme/app_text.dart';
import 'cue_sheet.dart';
import 'cue_toast.dart';
import 'list_widgets.dart';

/// The reasons a person can pick. "Betting or gambling" exists only here, as
/// a report reason. The product has no betting and no money.
const List<String> kReportReasons = [
  'Spam or ads',
  'Abuse or harassment',
  'Fake score or result',
  'Betting or gambling',
  'Something else',
];

/// Asks why a post or a user is being reported, sends it and goes to the feed.
Future<void> showReportSheet(BuildContext context, {required String targetId}) {
  final container = ProviderScope.containerOf(context);
  final router = GoRouter.of(context);

  return showCueSheet<void>(
    context,
    builder: (sheetContext) => [
      const Text('Why are you reporting this?', style: AppText.title),
      Column(
        children: [
          for (final reason in kReportReasons)
            CueListRow(
              title: reason,
              showChevron: false,
              onTap: () async {
                Navigator.of(sheetContext).pop();
                await container
                    .read(feedRepositoryProvider)
                    .report(targetId: targetId, reason: reason);
                router.go(Routes.feed);
                showCueToast('Report sent. Thanks for keeping CueUp fair.');
              },
            ),
        ],
      ),
    ],
  );
}
