import '../models/person.dart';

abstract interface class FriendsRepository {
  /// Any person by id, including the signed-in player ([Person.meId]).
  Future<Person?> person(String id);

  Future<List<Person>> friends();

  /// People on CueUp who are not friends and not blocked, filtered by
  /// [query] (name or username).
  Future<List<Person>> search(String query);

  /// People the player may know, shown while onboarding.
  Future<List<Person>> suggestions();

  Future<List<Person>> incomingRequests();

  Future<List<Person>> blocked();

  Future<void> sendRequest(String personId);

  Future<void> acceptRequest(String personId);

  Future<void> declineRequest(String personId);

  Future<void> removeFriend(String personId);

  Future<void> block(String personId);

  Future<void> unblock(String personId);
}
