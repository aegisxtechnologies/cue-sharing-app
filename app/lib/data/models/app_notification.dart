import 'package:flutter/foundation.dart';

enum NotificationKind { challenge, result, friendRequest, shabash, club }

/// Which screen a notification opens.
enum NotificationTarget {
  challengeIncoming,
  confirmResult,
  friendRequests,
  feed,
  clubDetail,
  play,
}

@immutable
class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.actor,
    required this.text,
    required this.when,
    required this.target,
    this.targetId,
    this.unread = false,
  });

  final String id;
  final NotificationKind kind;

  /// Shown in bold before [text].
  final String actor;
  final String text;
  final String when;
  final NotificationTarget target;
  final String? targetId;
  final bool unread;

  AppNotification copyWith({bool? unread}) {
    return AppNotification(
      id: id,
      kind: kind,
      actor: actor,
      text: text,
      when: when,
      target: target,
      targetId: targetId,
      unread: unread ?? this.unread,
    );
  }
}

enum ChallengeAudience { friends, anyone }

@immutable
class NotificationPrefs {
  const NotificationPrefs({
    this.challenges = true,
    this.results = true,
    this.friends = true,
    this.shabash = false,
  });

  final bool challenges;
  final bool results;
  final bool friends;
  final bool shabash;

  NotificationPrefs copyWith({
    bool? challenges,
    bool? results,
    bool? friends,
    bool? shabash,
  }) {
    return NotificationPrefs(
      challenges: challenges ?? this.challenges,
      results: results ?? this.results,
      friends: friends ?? this.friends,
      shabash: shabash ?? this.shabash,
    );
  }
}
