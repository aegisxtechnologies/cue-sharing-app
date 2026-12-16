import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/cue_toast.dart';
import '../../../core/widgets/no_connection_view.dart';
import '../../../core/widgets/screen_scaffold.dart';

/// 52 No connection.
class NoConnectionScreen extends StatelessWidget {
  const NoConnectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void retry() => showCueToast('Reconnecting…');

    return ScreenScaffold(
      footer: [CueButton(label: 'Try again', onPressed: retry)],
      children: [NoConnectionView(onRetry: retry, showButton: false)],
    );
  }
}
