import 'package:flutter/foundation.dart';

enum ChallengeDirection { incoming, outgoing }

enum ChallengeStatus { pending, accepted }

/// A challenge between two friends. The format is "15 reds", "10 reds" or
/// "6 reds". [frames] is 1, 3 or 5 (best of).
@immutable
class Challenge {
  const Challenge({
    required this.id,
    required this.opponentId,
    required this.direction,
    required this.status,
    required this.format,
    required this.frames,
    required this.clubId,
    required this.when,
    this.message = '',
  });

  final String id;
  final String opponentId;
  final ChallengeDirection direction;
  final ChallengeStatus status;
  final String format;
  final int frames;
  final String clubId;
  final String when;
  final String message;

  bool get isIncomingPending =>
      direction == ChallengeDirection.incoming &&
      status == ChallengeStatus.pending;

  Challenge copyWith({ChallengeStatus? status}) {
    return Challenge(
      id: id,
      opponentId: opponentId,
      direction: direction,
      status: status ?? this.status,
      format: format,
      frames: frames,
      clubId: clubId,
      when: when,
      message: message,
    );
  }
}

/// What the player picks on the "Set up the match" screen.
@immutable
class ChallengeDraft {
  const ChallengeDraft({
    this.opponentId,
    this.format = '15 reds',
    this.frames = 3,
    this.clubId = '1',
    this.when = 'Tonight',
    this.message = '',
  });

  final String? opponentId;
  final String format;
  final int frames;
  final String clubId;
  final String when;
  final String message;

  ChallengeDraft copyWith({
    String? opponentId,
    String? format,
    int? frames,
    String? clubId,
    String? when,
    String? message,
  }) {
    return ChallengeDraft(
      opponentId: opponentId ?? this.opponentId,
      format: format ?? this.format,
      frames: frames ?? this.frames,
      clubId: clubId ?? this.clubId,
      when: when ?? this.when,
      message: message ?? this.message,
    );
  }
}
