import '../models/app_notification.dart';
import '../models/person.dart';

abstract interface class ProfileRepository {
  Future<Person> me();

  /// [startingRating] is applied only when creating a profile.
  Future<Person> updateMe({
    String? name,
    String? handle,
    String? city,
    StartingRating? startingRating,
  });

  /// True when nobody else has this username. Checked before saving, so the
  /// player is told early instead of after the last onboarding step.
  Future<bool> isUsernameFree(String handle);

  Future<List<AppNotification>> notifications();

  Future<void> markNotificationRead(String id);

  Future<void> markAllNotificationsRead();

  Future<NotificationPrefs> notificationPrefs();

  Future<void> setNotificationPrefs(NotificationPrefs prefs);

  Future<ChallengeAudience> challengeAudience();

  Future<void> setChallengeAudience(ChallengeAudience audience);
}
