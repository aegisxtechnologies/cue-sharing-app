import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// How the signed-in player relates to another person.
enum Relation { me, friend, incoming, requested, none, blocked }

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
  }) {
    return Person(
      id: id,
      name: name ?? this.name,
      handle: handle ?? this.handle,
      city: city ?? this.city,
      rating: rating ?? this.rating,
      color: color,
      relation: relation ?? this.relation,
    );
  }
}
