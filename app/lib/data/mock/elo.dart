import 'dart:math' as math;

/// Rating of the seeded mock player before profile setup.
const int kStartRating = 1200;

/// Elo K factor.
const int kEloK = 24;

/// Rating change for the player whose rating is [rating].
///
/// MOCK ONLY. In production the rating is written by a Cloud Function after
/// both players confirm a result. The app never computes or writes it. This
/// lives in `data/mock/` so the in-memory repositories can show the same
/// behaviour as the prototype.
///
/// Rounds half up, like JavaScript's `Math.round`, so the numbers match
/// `prototype/CueUp-Phase1-screens.html` exactly.
int eloDelta({
  required int rating,
  required int opponentRating,
  required bool won,
  int k = kEloK,
}) {
  final expected = 1 / (1 + math.pow(10, (opponentRating - rating) / 400));
  final raw = k * ((won ? 1 : 0) - expected);
  return (raw + 0.5).floor();
}
