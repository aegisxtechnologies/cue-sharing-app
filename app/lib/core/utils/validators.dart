/// Pakistan mobile numbers are typed as 10 digits after +92, like 3XX XXXXXXX.
bool isValidMobile(String digits) =>
    digits.replaceAll(RegExp(r'\D'), '').length >= 10;

/// The sign-in code is 6 digits.
const int kOtpLength = 6;

bool isCompleteOtp(String code) => code.length == kOtpLength;

/// Names that belong to CueUp. Same list as `validHandle` in firestore.rules.
const List<String> kReservedUsernames = [
  'cue',
  'cueup',
  'admin',
  'support',
  'official',
  'pbsa',
  'staff',
  'help',
  'moderator',
];

final RegExp _usernameShape = RegExp(r'^[a-z0-9_]{3,20}$');

/// Whole words a display name may not use, so nobody poses as the CueUp
/// team. Same pattern as validName() in firebase/firestore.rules.
final RegExp _officialWords = RegExp(
  r'^(.*[^a-z])?(cue ?up|admin|administrator|moderator|official|support|staff|pbsa|team cueup)([^a-z].*)?$',
);

/// The wording for what is wrong with a display name, or null when it is fine.
String? nameProblem(String input) {
  final name = input.trim();
  if (name.isEmpty) return 'Enter your name';
  if (name.length > 50) return 'Use 50 letters or fewer for your name';
  if (_officialWords.hasMatch(name.toLowerCase())) {
    return 'That name looks like the CueUp team. Use your own name.';
  }
  return null;
}

/// The wording for what is wrong with a username, or null when it is fine.
/// Same rules as `validHandle` in firestore.rules (it is lower-cased first).
String? usernameProblem(String input) {
  final handle = input.trim().toLowerCase();
  if (handle.isEmpty) return 'Choose a username';
  if (!_usernameShape.hasMatch(handle)) {
    return 'Use 3 to 20 letters, numbers or _ for your username';
  }
  if (kReservedUsernames.contains(handle)) {
    return 'That username is not available. Try another.';
  }
  return null;
}
