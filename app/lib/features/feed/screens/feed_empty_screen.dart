import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/notification_bell.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../widgets/feed_empty_body.dart';

/// 09 Feed, new user. Where "Done" on the onboarding lands.
class FeedEmptyScreen extends StatelessWidget {
  const FeedEmptyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ScreenScaffold(
      header: CueTabHeader(
        title: 'Feed',
        subtitle: 'Friends and clubs',
        actions: [NotificationBell()],
      ),
      children: [FeedEmptyBody()],
    );
  }
}
