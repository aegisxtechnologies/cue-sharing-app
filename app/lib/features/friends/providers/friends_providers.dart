import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/state_holder.dart';
import '../../../data/models/match_record.dart';
import '../../../data/models/person.dart';
import '../../../data/providers.dart';

/// The text in the "Add a friend" search field.
final addFriendQueryProvider = holder<String>('');

/// One row on the leaderboard.
class LeaderboardEntry {
  const LeaderboardEntry({required this.person, required this.rank});

  final Person person;
  final int rank;
}

/// The player and their friends, highest rating first.
final leaderboardProvider = FutureProvider<List<LeaderboardEntry>>((ref) async {
  final me = await ref.watch(meProvider.future);
  final friends = await ref.watch(friendsProvider.future);
  final all = [me, ...friends]..sort((a, b) => b.rating.compareTo(a.rating));
  return [
    for (var i = 0; i < all.length; i++)
      LeaderboardEntry(person: all[i], rank: i + 1),
  ];
});

/// A friend and the confirmed matches against them.
class FriendProfileView {
  const FriendProfileView({
    required this.friend,
    required this.headToHead,
    required this.matches,
  });

  final Person friend;
  final HeadToHead headToHead;
  final List<MatchRecord> matches;
}

final friendProfileViewProvider =
    FutureProvider.family<FriendProfileView, String>((ref, id) async {
      final friend = await ref.watch(personProvider(id).future);
      if (friend == null) throw StateError('No person with id $id');
      final matches = (await ref.watch(matchesProvider.future))
          .where((m) => m.isConfirmed && m.opponentId == id)
          .toList();
      return FriendProfileView(
        friend: friend,
        headToHead: await ref.watch(headToHeadProvider(id).future),
        matches: matches,
      );
    });

class FriendsActions {
  FriendsActions(this._ref);

  final Ref _ref;

  Future<void> sendRequest(String id) async {
    await _ref.read(friendsRepositoryProvider).sendRequest(id);
    _ref.refreshAllData();
  }

  Future<void> accept(String id) async {
    await _ref.read(friendsRepositoryProvider).acceptRequest(id);
    _ref.refreshAllData();
  }

  Future<void> decline(String id) async {
    await _ref.read(friendsRepositoryProvider).declineRequest(id);
    _ref.refreshAllData();
  }

  Future<void> remove(String id) async {
    await _ref.read(friendsRepositoryProvider).removeFriend(id);
    _ref.refreshAllData();
  }

  Future<void> block(String id) async {
    await _ref.read(friendsRepositoryProvider).block(id);
    _ref.refreshAllData();
  }

  Future<void> unblock(String id) async {
    await _ref.read(friendsRepositoryProvider).unblock(id);
    _ref.refreshAllData();
  }
}

final friendsActionsProvider = Provider<FriendsActions>(FriendsActions.new);
