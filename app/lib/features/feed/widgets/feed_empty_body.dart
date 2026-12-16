import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/cue_toast.dart';
import '../../../core/widgets/empty_state.dart';

/// "Your feed is empty" with two ways to fix it.
class FeedEmptyBody extends StatelessWidget {
  const FeedEmptyBody({super.key});

  static const _dots = [
    Color(0xFFF2C14E),
    Color(0xFFE8604C),
    Color(0xFF86B7F2),
    Color(0xFF6FD6A0),
    Color(0xFFB58AE8),
  ];

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      // Five 22 dp dots, each overlapping the last by 6 dp.
      leading: ExcludeSemantics(
        child: SizedBox(
          width: 16.0 * (_dots.length - 1) + 22,
          height: 22,
          child: Stack(
            children: [
              for (var i = 0; i < _dots.length; i++)
                Positioned(
                  left: i * 16.0,
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: _dots[i],
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.bg, width: 2),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      title: 'Your feed is empty',
      message: 'Add friends to see their results and breaks here.',
      actions: [
        CueButton(
          label: 'Find friends',
          onPressed: () => context.push(Routes.addFriend),
        ),
        CueButton(
          label: 'Invite on WhatsApp',
          kind: CueButtonKind.outline,
          onPressed: () => showCueToast('Opens WhatsApp with your invite link'),
        ),
      ],
    );
  }
}
