import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

import '../repositories/auth_repository.dart';
import 'firebase_bootstrap.dart' show kEmulatorHost;
import 'firebase_services.dart';

/// Phone number sign-in (+92) with Firebase Authentication.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._fb);

  final FirebaseServices _fb;

  String? _verificationId;
  int? _resendToken;

  @override
  bool get isSignedIn => _fb.auth.currentUser != null;

  @override
  Future<bool> hasProfile() async {
    if (_fb.auth.currentUser == null) return false;
    return (await _fb.meDoc.get()).exists;
  }

  @override
  Future<bool> signInWithGoogle() async {
    try {
      await _fb.auth.signInWithProvider(GoogleAuthProvider());
      return true;
    } on FirebaseAuthException catch (e) {
      // The player closed the Google picker.
      if (e.code == 'canceled' ||
          e.code == 'web-context-canceled' ||
          e.code == 'popup-closed-by-user') {
        return false;
      }
      rethrow;
    }
  }

  @override
  Future<bool> signInAsTestPlayer(String name) async {
    // Never against a real project: these accounts have a known password.
    if (kEmulatorHost.isEmpty) {
      throw StateError('Test players only exist on the local emulators.');
    }
    final email = '${name.toLowerCase()}@test.cueup.local';
    const password = 'password123';
    try {
      await _fb.auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      if (e.code != 'user-not-found' && e.code != 'invalid-credential') rethrow;
      await _fb.auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
    }
    return true;
  }

  @override
  Future<void> sendOtp(String phoneDigits) async {
    final sent = Completer<void>();
    await _fb.auth.verifyPhoneNumber(
      phoneNumber: '+92$phoneDigits',
      timeout: const Duration(seconds: 60),
      forceResendingToken: _resendToken,
      // Instant verification on some phones. The code screen still runs, so
      // there is nothing to do here.
      verificationCompleted: (_) {},
      verificationFailed: (error) {
        if (!sent.isCompleted) sent.completeError(error);
      },
      codeSent: (verificationId, resendToken) {
        _verificationId = verificationId;
        _resendToken = resendToken;
        if (!sent.isCompleted) sent.complete();
      },
      codeAutoRetrievalTimeout: (verificationId) {
        _verificationId ??= verificationId;
      },
    );
    await sent.future;
  }

  @override
  Future<bool> verifyOtp(String code) async {
    final id = _verificationId;
    if (id == null) return false;
    try {
      await _fb.auth.signInWithCredential(
        PhoneAuthProvider.credential(verificationId: id, smsCode: code),
      );
      return true;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'invalid-verification-code' ||
          e.code == 'invalid-verification-id' ||
          e.code == 'session-expired') {
        return false;
      }
      rethrow;
    }
  }

  @override
  Future<void> signOut() async {
    _verificationId = null;
    _resendToken = null;
    await _fb.auth.signOut();
  }

  @override
  Future<void> deleteAccount() async {
    // A Cloud Function removes the profile, posts, matches and the sign-in.
    await _fb.callFunction('deleteAccount', const {});
    await _fb.auth.signOut();
  }
}
