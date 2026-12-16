import 'package:material_ui/material_ui.dart';

import 'async_body.dart';
import 'cue_card.dart';

/// Grey placeholders shaped like the feed. Shown while the feed loads.
class FeedSkeleton extends StatelessWidget {
  const FeedSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading your feed',
      liveRegion: true,
      child: Column(
        children: [
          const CueCard(
            child: Row(
              children: [
                SkeletonBox(width: 40, height: 40, circle: true),
                SizedBox(width: 12),
                Expanded(child: SkeletonBox()),
              ],
            ),
          ),
          for (var i = 0; i < 3; i++) ...[
            const SizedBox(height: 12),
            CueCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      SkeletonBox(width: 40, height: 40, circle: true),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FractionallySizedBox(
                              widthFactor: 0.46,
                              child: SkeletonBox(),
                            ),
                            SizedBox(height: 8),
                            FractionallySizedBox(
                              widthFactor: 0.3,
                              child: SkeletonBox(height: 10),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const FractionallySizedBox(
                    widthFactor: 0.92,
                    child: SkeletonBox(),
                  ),
                  const SizedBox(height: 12),
                  const FractionallySizedBox(
                    widthFactor: 0.68,
                    child: SkeletonBox(),
                  ),
                  if (i == 0) ...[
                    const SizedBox(height: 12),
                    const SkeletonBox(height: 72, radius: 12),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
