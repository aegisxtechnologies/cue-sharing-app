import '../models/club.dart';

abstract interface class ClubsRepository {
  Future<List<Club>> clubs();

  Future<void> toggleJoin(String clubId);

  /// Sends a club for review. Clubs are checked before they appear.
  Future<void> suggest({
    required String name,
    required String area,
    required String city,
    String ownerPhone = '',
  });
}
