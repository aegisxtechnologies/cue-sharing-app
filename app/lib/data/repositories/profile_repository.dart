import '../models/app_notification.dart';
import '../models/person.dart';

abstract interface class ProfileRepository {
  Future<Person> me();

  Future<Person> updateMe({String? name, String? handle, String? city});

  Future<List<AppNotification>> notifications();

  Future<void> markNotificationRead(String id);

  Future<void> markAllNotificationsRead();

  Future<NotificationPrefs> notificationPrefs();

  Future<void> setNotificationPrefs(NotificationPrefs prefs);

  Future<ChallengeAudience> challengeAudience();

  Future<void> setChallengeAudience(ChallengeAudience audience);
}
