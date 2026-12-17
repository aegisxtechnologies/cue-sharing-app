import 'package:cueup/data/mock/elo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the sample player starts at 1200 and K is 24', () {
    expect(kStartRating, 1200);
    expect(kEloK, 24);
  });

  test('equal ratings move 12 points each way', () {
    expect(eloDelta(rating: 1200, opponentRating: 1200, won: true), 12);
    expect(eloDelta(rating: 1200, opponentRating: 1200, won: false), -12);
  });

  test('beating a stronger player pays more than beating a weaker one', () {
    final upset = eloDelta(rating: 1200, opponentRating: 1310, won: true);
    final expected = eloDelta(rating: 1310, opponentRating: 1200, won: true);
    expect(upset, 16);
    expect(expected, 8);
    expect(upset, greaterThan(expected));
  });

  test('a win and a loss between the same two players cancel out', () {
    final win = eloDelta(rating: 1200, opponentRating: 1255, won: true);
    final loss = eloDelta(rating: 1255, opponentRating: 1200, won: false);
    expect(win, -loss);
  });
}
