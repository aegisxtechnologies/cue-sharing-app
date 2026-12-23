import 'package:flutter/foundation.dart';

/// Where a result is in the confirmation flow.
///
/// A result only counts once the other player confirms it. Until then it is
/// [awaiting] (I entered it) or [toConfirm] (they entered it). The rating
/// changes only when a match becomes [confirmed].
enum MatchStatus { confirmed, toConfirm, awaiting, disputed }

@immutable
class MatchRecord {
  const MatchRecord({
    required this.id,
    required this.opponentId,
    required this.mine,
    required this.theirs,
    required this.format,
    required this.frames,
    required this.clubId,
    required this.when,
    required this.status,
    this.highBreak = 0,
    this.delta = 0,
  });

  final String id;
  final String opponentId;
  final int mine;
  final int theirs;
  final String format;
  final int frames;
  final String clubId;
  final String when;
  final MatchStatus status;
  final int highBreak;

  /// Rating change for the signed-in player. Set when the match is confirmed.
  final int delta;

  bool get won => mine > theirs;
  bool get isConfirmed => status == MatchStatus.confirmed;

  MatchRecord copyWith({MatchStatus? status, int? delta, String? when}) {
    return MatchRecord(
      id: id,
      opponentId: opponentId,
      mine: mine,
      theirs: theirs,
      format: format,
      frames: frames,
      clubId: clubId,
      when: when ?? this.when,
      status: status ?? this.status,
      highBreak: highBreak,
      delta: delta ?? this.delta,
    );
  }
}

/// Totals for the signed-in player, from confirmed matches only.
@immutable
class PlayerStats {
  const PlayerStats({
    required this.played,
    required this.won,
    required this.bestBreak,
  });

  /// Totals from confirmed matches only. Pending and disputed ones do not
  /// count.
  factory PlayerStats.from(Iterable<MatchRecord> matches) {
    final confirmed = matches.where((m) => m.isConfirmed).toList();
    var best = 0;
    for (final m in confirmed) {
      if (m.highBreak > best) best = m.highBreak;
    }
    return PlayerStats(
      played: confirmed.length,
      won: confirmed.where((m) => m.won).length,
      bestBreak: best,
    );
  }

  final int played;
  final int won;
  final int bestBreak;

  int get lost => played - won;
}

/// Head-to-head record against one friend.
@immutable
class HeadToHead {
  const HeadToHead(this.won, this.lost);

  /// From confirmed matches only.
  factory HeadToHead.from(Iterable<MatchRecord> matches, String opponentId) {
    final games = matches.where(
      (m) => m.isConfirmed && m.opponentId == opponentId,
    );
    return HeadToHead(
      games.where((m) => m.won).length,
      games.where((m) => !m.won).length,
    );
  }

  final int won;
  final int lost;

  bool get hasPlayed => won + lost > 0;
}
