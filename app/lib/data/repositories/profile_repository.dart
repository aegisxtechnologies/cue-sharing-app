import 'dart:typed_data';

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

  /// Saves a new profile photo (JPEG, PNG or WebP, under 2 MB) and puts it on
  /// the profile. The profile must exist already.
  Future<void> setPhoto(Uint8List bytes);

  /// The most recent notifications, newest first.
  Future<List<AppNotification>> notifications();

  /// The kind of each notification that arrives while the app is open. Every
  /// challenge, result and friend request from another player comes with a
  /// notification, so the app reads those again only when one arrives.
  Stream<NotificationKind> newNotifications();

  Future<void> markNotificationRead(String id);

  Future<void> markAllNotificationsRead();

  Future<NotificationPrefs> notificationPrefs();

  Future<void> setNotificationPrefs(NotificationPrefs prefs);

  Future<ChallengeAudience> challengeAudience();

  Future<void> setChallengeAudience(ChallengeAudience audience);
}
