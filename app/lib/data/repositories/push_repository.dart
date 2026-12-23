/// Push notifications to this phone (Firebase Cloud Messaging).
///
/// The notifications themselves are written by Cloud Functions, which also
/// send the push. This side only registers the phone and shows a message
/// that arrives while the app is open.
abstract interface class PushRepository {
  /// Starts once at launch. Whenever a player is signed in, asks for
  /// permission (Android 13 and later) and registers this phone for them.
  void start();

  /// Called before signing out, while still signed in: this phone stops
  /// getting that player's notifications.
  Future<void> forgetThisPhone();

  /// The text of each push that arrives while the app is open.
  Stream<String> get foregroundMessages;
}

/// The sample data has no push.
class NoPushRepository implements PushRepository {
  const NoPushRepository();

  @override
  void start() {}

  @override
  Future<void> forgetThisPhone() async {}

  @override
  Stream<String> get foregroundMessages => const Stream.empty();
}
