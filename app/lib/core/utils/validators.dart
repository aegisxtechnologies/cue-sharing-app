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
