import 'package:cueup/data/models/match_record.dart';
import 'package:cueup/data/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Product rule 2: a result counts only after the other player confirms it,
/// and the rating changes only then. There is a dispute path.
void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
  });

  Future<int> myRating() async {
    container.invalidate(meProvider);
    return (await container.read(meProvider.future)).rating;
  }

  Future<String> firstChallengeId() async {
    final list = await container.read(playRepositoryProvider).challenges();
    return list.first.id;
  }

  test('a submitted result waits and does not move the rating', () async {
    final before = await myRating();
    final play = container.read(playRepositoryProvider);

    final match = await play.submitResult(
      challengeId: await firstChallengeId(),
      mine: 3,
      theirs: 1,
      highBreak: 40,
    );

    expect(match.status, MatchStatus.awaiting);
    expect(await myRating(), before);
  });

  test('the rating moves only after the opponent confirms', () async {
    final before = await myRating();
    final play = container.read(playRepositoryProvider);
    final match = await play.submitResult(
      challengeId: await firstChallengeId(),
      mine: 3,
      theirs: 1,
      highBreak: 40,
    );

    final confirmed = await play.simulateOpponentConfirm(match.id);

    expect(confirmed.status, MatchStatus.confirmed);
    expect(await myRating(), before + confirmed.delta);
    expect(confirmed.delta, greaterThan(0));
  });

  test('a dispute leaves the rating alone', () async {
    final before = await myRating();
    final play = container.read(playRepositoryProvider);
    final match = await play.submitResult(
      challengeId: await firstChallengeId(),
      mine: 1,
      theirs: 3,
      highBreak: 12,
    );

    await play.disputeResult(match.id, reason: 'Wrong frame count');

    // As in the prototype, the disputed result is taken back.
    final matches = await play.matches();
    expect(matches.any((m) => m.id == match.id), isFalse);
    expect(await myRating(), before);
  });

  test('a match cannot end in a draw', () async {
    final play = container.read(playRepositoryProvider);
    expect(
      () async => play.submitResult(
        challengeId: await firstChallengeId(),
        mine: 2,
        theirs: 2,
        highBreak: 0,
      ),
      throwsArgumentError,
    );
  });
}
