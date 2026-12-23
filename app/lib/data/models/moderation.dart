import 'package:flutter/foundation.dart';

/// A report a player sent about a post or a player, for moderators.
@immutable
class ModerationReport {
  const ModerationReport({
    required this.id,
    required this.reason,
    required this.targetId,
    required this.targetIsPost,
    required this.targetText,
    required this.reporterName,
    required this.when,
  });

  final String id;

  /// The wording from the report sheet, such as "Betting or gambling".
  final String reason;
  final String targetId;
  final bool targetIsPost;

  /// The post's text, or the reported player's name.
  final String targetText;
  final String reporterName;
  final String when;
}

/// A disputed result, kept by the disputeMatch function.
@immutable
class ModerationDispute {
  const ModerationDispute({
    required this.id,
    required this.reason,
    required this.disputedByName,
    required this.enteredByName,
    required this.score,
    required this.when,
  });

  final String id;
  final String reason;
  final String disputedByName;
  final String enteredByName;

  /// The score as it was entered, such as "3–1".
  final String score;
  final String when;
}

/// A club a player suggested.
@immutable
class ClubSuggestion {
  const ClubSuggestion({
    required this.id,
    required this.name,
    required this.area,
    required this.city,
    required this.ownerPhone,
    required this.suggestedByName,
    required this.when,
  });

  final String id;
  final String name;
  final String area;
  final String city;

  /// Seen by moderators only, to check the club.
  final String ownerPhone;
  final String suggestedByName;
  final String when;
}
