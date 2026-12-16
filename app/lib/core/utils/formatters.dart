/// Cities offered when setting up or editing a profile.
const List<String> kProfileCities = [
  'Karachi',
  'Lahore',
  'Islamabad',
  'Rawalpindi',
  'Peshawar',
  'Quetta',
  'Other',
];

/// A rating change with its sign: "+11", "-9", "0".
String formatDelta(int delta) => delta > 0 ? '+$delta' : '$delta';

/// "1 friend" or "3 friends".
String plural(int count, String one, [String? many]) =>
    '$count ${count == 1 ? one : (many ?? '${one}s')}';
