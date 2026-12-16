/// Phone number sign-in only (+92). No email, no password.
abstract interface class AuthRepository {
  /// Sends a 6-digit code by SMS. [phoneDigits] is the 10 digits after +92.
  Future<void> sendOtp(String phoneDigits);

  /// Returns true when [code] is right.
  Future<bool> verifyOtp(String code);

  Future<void> signOut();

  /// Removes the profile, rating, posts and match history.
  Future<void> deleteAccount();
}
