import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/club.dart';
import '../../../data/models/match_record.dart';
import '../../../data/models/person.dart';
import '../../../data/models/app_notification.dart';
import '../../../data/providers.dart';

/// Everything on the Profile tab.
@immutable
class ProfileView {
  const ProfileView({
    required this.me,
    required this.stats,
    required this.friendCount,
    required this.joinedClubs,
  });

  final Person me;
  final PlayerStats stats;
  final int friendCount;
  final List<Club> joinedClubs;

  /// "Crystal Cue Club and more", or a nudge if there is none.
  String get clubsSubtitle {
    if (joinedClubs.isEmpty) return 'Find a club';
    return joinedClubs.length > 1
        ? '${joinedClubs.first.name} and more'
        : joinedClubs.first.name;
  }
}

final profileViewProvider = FutureProvider<ProfileView>((ref) async {
  final clubs = await ref.watch(clubsProvider.future);
  return ProfileView(
    me: await ref.watch(meProvider.future),
    stats: await ref.watch(statsProvider.future),
    friendCount: (await ref.watch(friendsProvider.future)).length,
    joinedClubs: clubs.where((c) => c.joined).toList(),
  );
});

class ProfileActions {
  ProfileActions(this._ref);

  final Ref _ref;

  Future<void> save({
    required String name,
    required String handle,
    required String city,
  }) async {
    await _ref
        .read(profileRepositoryProvider)
        .updateMe(name: name, handle: handle, city: city);
    _ref.refreshAllData();
  }

  Future<void> setPhoto(Uint8List bytes) async {
    await _ref.read(profileRepositoryProvider).setPhoto(bytes);
    _ref.refreshAllData();
  }

  Future<void> markRead(String notificationId) async {
    await _ref
        .read(profileRepositoryProvider)
        .markNotificationRead(notificationId);
    _ref.refreshAllData();
  }

  Future<void> markAllRead() async {
    await _ref.read(profileRepositoryProvider).markAllNotificationsRead();
    _ref.refreshAllData();
  }

  Future<void> setPrefs(NotificationPrefs prefs) async {
    await _ref.read(profileRepositoryProvider).setNotificationPrefs(prefs);
    _ref.refreshAllData();
  }

  Future<void> setAudience(ChallengeAudience audience) async {
    await _ref.read(profileRepositoryProvider).setChallengeAudience(audience);
    _ref.refreshAllData();
  }

  Future<void> unblock(String personId) async {
    await _ref.read(friendsRepositoryProvider).unblock(personId);
    _ref.refreshAllData();
  }

  Future<void> signOut() async {
    // Stop this player's notifications reaching this phone first, while still
    // signed in.
    await _ref.read(pushRepositoryProvider).forgetThisPhone();
    await _ref.read(authRepositoryProvider).signOut();
    _clearSignInFields();
  }

  Future<void> deleteAccount() async {
    await _ref.read(authRepositoryProvider).deleteAccount();
    _clearSignInFields();
  }

  void _clearSignInFields() {
    _ref.read(phoneProvider.notifier).set('');
    _ref.read(otpCodeProvider.notifier).set('');
  }
}

final profileActionsProvider = Provider<ProfileActions>(ProfileActions.new);
