import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/cue_icons.dart';
import 'cue_button.dart';
import 'empty_state.dart';

/// The body of the "No connection" state: a wifi-off icon, a message and a
/// "Try again" button.
class NoConnectionView extends StatelessWidget {
  const NoConnectionView({
    required this.onRetry,
    this.showButton = true,
    super.key,
  });

  final VoidCallback onRetry;

  /// The stand-alone screen puts the button in its footer instead.
  final bool showButton;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        EmptyState(
          topPadding: 170,
          leading: Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: AppColors.surface2,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              CueIcons.wifiOff,
              size: 32,
              color: AppColors.muted,
            ),
          ),
          title: 'No connection',
          message:
              'CueUp needs the internet to load your friends and challenges. '
              'Check your connection and try again.',
        ),
        if (showButton) ...[
          const SizedBox(height: 24),
          CueButton(label: 'Try again', onPressed: onRetry),
        ],
      ],
    );
  }
}
