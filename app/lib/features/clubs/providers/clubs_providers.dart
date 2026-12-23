import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/state_holder.dart';
import '../../../data/models/club.dart';
import '../../../data/models/person.dart';
import '../../../data/providers.dart';

/// City chips on the Clubs tab.
const List<String> kClubCities = [
  'All',
  'Karachi',
  'Lahore',
  'Islamabad',
  'Rawalpindi',
];

final clubCityFilterProvider = holder<String>('All');
final clubSearchProvider = holder<String>('');

/// Clubs after the city chip and the search field are applied.
final visibleClubsProvider = FutureProvider<List<Club>>((ref) async {
  final all = await ref.watch(clubsProvider.future);
  final city = ref.watch(clubCityFilterProvider);
  final query = ref.watch(clubSearchProvider).trim().toLowerCase();
  return all
      .where((c) => city == 'All' || c.city == city)
      .where(
        (c) =>
            query.isEmpty ||
            c.name.toLowerCase().contains(query) ||
            c.area.toLowerCase().contains(query),
      )
      .toList();
});

/// A club and the people the player can see there.
@immutable
class ClubView {
  const ClubView({required this.club, required this.people});

  final Club club;
  final List<Person> people;

  /// Members shown on the club, plus the player if they joined.
  int get memberCount => club.members + (club.joined && club.id != '1' ? 1 : 0);
}

final clubViewProvider = FutureProvider.family<ClubView, String>((
  ref,
  id,
) async {
  final club = await ref.watch(clubProvider(id).future);
  final friends = await ref.watch(friendsProvider.future);
  final memberIds = await ref.watch(clubsRepositoryProvider).membersAmong(id, [
    for (final f in friends) f.id,
  ]);
  final people = <Person>[];
  for (final memberId in memberIds) {
    final p = await ref.watch(personProvider(memberId).future);
    if (p != null) people.add(p);
  }
  return ClubView(club: club, people: people);
});

class ClubsActions {
  ClubsActions(this._ref);

  final Ref _ref;

  /// Returns the club as it is after the change.
  Future<Club> toggleJoin(String clubId) async {
    await _ref.read(clubsRepositoryProvider).toggleJoin(clubId);
    _ref.refreshAllData();
    final clubs = await _ref.read(clubsRepositoryProvider).clubs();
    return clubs.firstWhere((c) => c.id == clubId);
  }

  Future<void> suggest({
    required String name,
    required String area,
    required String city,
    String ownerPhone = '',
  }) {
    return _ref
        .read(clubsRepositoryProvider)
        .suggest(name: name, area: area, city: city, ownerPhone: ownerPhone);
  }
}

final clubsActionsProvider = Provider<ClubsActions>(ClubsActions.new);
