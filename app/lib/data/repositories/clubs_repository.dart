import '../models/club.dart';

abstract interface class ClubsRepository {
  Future<List<Club>> clubs();

  /// Which of [ids] are members of the club. The club screen asks about the
  /// player's friends only, so a big club is never read member by member.
  Future<List<String>> membersAmong(String clubId, List<String> ids);

  Future<void> toggleJoin(String clubId);

  /// Sends a club for review. Clubs are checked before they appear.
  Future<void> suggest({
    required String name,
    required String area,
    required String city,
    String ownerPhone = '',
  });
}
