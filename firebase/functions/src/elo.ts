/** Starting rating for every new player. */
export const START_RATING = 1200;

/** Elo K factor. */
export const ELO_K = 24;

/**
 * Rating change for the player whose rating is `rating`.
 *
 * Rounds half up like JavaScript's Math.round, the same as the Dart mock in
 * app/lib/data/mock/elo.dart and the prototype, so the numbers agree.
 */
export function eloDelta(
  rating: number,
  opponentRating: number,
  won: boolean,
  k: number = ELO_K,
): number {
  const expected = 1 / (1 + Math.pow(10, (opponentRating - rating) / 400));
  return Math.round(k * ((won ? 1 : 0) - expected));
}
