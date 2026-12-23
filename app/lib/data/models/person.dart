import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// How the signed-in player relates to another person.
enum Relation { me, friend, incoming, requested, none, blocked }

enum RatingTier {
  beginner('Beginner'),
  intermediate('Intermediate'),
  shotmaker('Shotmaker'),
  breakBuilder('Break Builder'),
  clubAce('Club Ace'),
  cueMaster('Cue Master'),
  snookerLegend('Snooker Legend');

  const RatingTier(this.label);

  final String label;

  static RatingTier forRating(int rating) => switch (rating) {
    < 400 => beginner,
    < 800 => intermediate,
    < 1200 => shotmaker,
    < 1600 => breakBuilder,
    < 2000 => clubAce,
    < 2400 => cueMaster,
    _ => snookerLegend,
  };
}

enum StartingRating {
  beginner(200),
  intermediate(600),
  shotmaker(900),
  breakBuilder(1200),
  clubAce(1600),
  cueMaster(2000),
  snookerLegend(2400);

  const StartingRating(this.elo);

  final int elo;

  String get label => RatingTier.forRating(elo).label;
}

/// A player. The signed-in player has id [Person.meId].
///
/// There is deliberately no phone number here. A phone number is never shown
/// to another user.
@immutable
class Person {
  const Person({
    required this.id,
    required this.name,
    required this.handle,
    required this.city,
    required this.rating,
    required this.color,
    this.relation = Relation.none,
    this.photoUrl,
  });

  static const String meId = 'me';
  static const String cueUpId = 'cue';

  final String id;
  final String name;
  final String handle;
  final String city;
  final int rating;

  /// Avatar ring colour.
  final Color color;
  final Relation relation;

  /// The profile photo, or null to show initials.
  final String? photoUrl;

  bool get isMe => id == meId;
  bool get isFriend => relation == Relation.friend;

  String get firstName => name.split(' ').first;

  String get initials => name
      .split(' ')
      .where((w) => w.isNotEmpty)
      .take(2)
      .map((w) => w[0])
      .join();

  Person copyWith({
    String? name,
    String? handle,
    String? city,
    int? rating,
    Relation? relation,
    String? photoUrl,
  }) {
    return Person(
      id: id,
      name: name ?? this.name,
      handle: handle ?? this.handle,
      city: city ?? this.city,
      rating: rating ?? this.rating,
      color: color,
      relation: relation ?? this.relation,
      photoUrl: photoUrl ?? this.photoUrl,
    );
  }
}
