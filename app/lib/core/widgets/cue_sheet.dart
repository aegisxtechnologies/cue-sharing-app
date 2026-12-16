import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'screen_scaffold.dart';

/// Opens a bottom sheet in the app's style: radius 24 on top, a grab handle,
/// 16 dp side padding and 12 dp between the children.
///
/// The prototype's decline, cancel, dispute, post menu, sign out and delete
/// sheets are bottom sheets, not pages.
Future<T?> showCueSheet<T>(
  BuildContext context, {
  required List<Widget> Function(BuildContext sheetContext) builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    builder: (sheetContext) {
      return SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 4),
                  decoration: BoxDecoration(
                    color: AppColors.line2,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ...spaced(builder(sheetContext)),
            ],
          ),
        ),
      );
    },
  );
}
