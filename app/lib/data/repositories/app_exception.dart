/// An error with wording a player can read. The app shows [message] in a toast
/// (see `main.dart`), so a repository can say "slow down" or "username taken"
/// without every screen catching it.
class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}
