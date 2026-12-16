import 'package:flutter/foundation.dart';

@immutable
class Club {
  const Club({
    required this.id,
    required this.name,
    required this.area,
    required this.city,
    required this.tables,
    required this.hours,
    required this.members,
    required this.about,
    this.joined = false,
    this.memberIds = const [],
  });

  final String id;
  final String name;
  final String area;
  final String city;
  final int tables;
  final String hours;

  /// Member count shown on the club, not counting the signed-in player.
  final int members;
  final String about;
  final bool joined;

  /// Players the signed-in player can see at this club (friends first).
  final List<String> memberIds;

  Club copyWith({bool? joined}) {
    return Club(
      id: id,
      name: name,
      area: area,
      city: city,
      tables: tables,
      hours: hours,
      members: members,
      about: about,
      joined: joined ?? this.joined,
      memberIds: memberIds,
    );
  }
}
