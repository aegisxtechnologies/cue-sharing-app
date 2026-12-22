/// Sign-in with a Google account. No password is stored by the app.
///
/// The phone code methods are kept for a later release but are not used by
/// the welcome screen.
abstract interface class AuthRepository {
  /// True when a player is already signed in, so the app can skip the
  /// welcome flow.
  bool get isSignedIn;

  /// True when the signed-in player has finished profile setup.
  Future<bool> hasProfile();

  /// Opens the Google account picker. Returns true when the player signed in,
  /// false when they closed the picker.
  Future<bool> signInWithGoogle();

  /// Signs in as a made-up player ("ali", "bob"...), creating the account on
  /// first use. Only for testing against the local Firebase emulators: the
  /// Firebase version refuses to run anywhere else.
  Future<bool> signInAsTestPlayer(String name);

  /// Sends a 6-digit code by SMS. [phoneDigits] is the 10 digits after +92.
  Future<void> sendOtp(String phoneDigits);

  /// Returns true when [code] is right.
  Future<bool> verifyOtp(String code);

  Future<void> signOut();

  /// Removes the profile, rating, posts and match history.
  Future<void> deleteAccount();
}
