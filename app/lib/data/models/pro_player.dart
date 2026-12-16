import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// A Pakistan pro. Profiles come from news reports. This is not an official
/// PBSA ranking and the UI must say so.
@immutable
class ProPlayer {
  const ProPlayer({
    required this.id,
    required this.name,
    required this.city,
    required this.tag,
    required this.color,
    required this.bio,
    required this.source,
  });

  final String id;
  final String name;
  final String city;
  final String tag;
  final Color color;
  final String bio;
  final String source;

  String get initials => name
      .split(' ')
      .where((w) => w.isNotEmpty)
      .take(2)
      .map((w) => w[0])
      .join();
}
