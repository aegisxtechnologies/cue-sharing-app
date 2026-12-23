import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../repositories/push_repository.dart';
import 'firebase_bootstrap.dart' show kEmulatorHost;
import 'firebase_services.dart';

/// Registers this phone's Cloud Messaging token in the signed-in player's
/// private settings (`fcmTokens`, at most 10 phones, see firestore.rules).
///
/// Off against the local emulators: Cloud Messaging has no emulator, and the
/// made-up demo project cannot hand out tokens.
///
/// Uses the FCM token API. firebase_messaging 17 marks it deprecated in favour
/// of registering by installation ID, but tokens are still what the Admin SDK
/// sends to (see firebase/functions/src/notifications.ts), so keep them until
/// both sides move together.
// ignore_for_file: deprecated_member_use
class FirebasePushRepository implements PushRepository {
  FirebasePushRepository(this._fb);

  final FirebaseServices _fb;
  final _messages = StreamController<String>.broadcast();
  bool _started = false;

  bool get _enabled => kEmulatorHost.isEmpty;

  @override
  Stream<String> get foregroundMessages => _messages.stream;

  @override
  void start() {
    if (!_enabled || _started) return;
    _started = true;
    _fb.auth.authStateChanges().listen((user) {
      if (user != null) unawaited(_register());
    });
    FirebaseMessaging.instance.onTokenRefresh.listen(_save);
    FirebaseMessaging.onMessage.listen((message) {
      final n = message.notification;
      final text = [n?.title, n?.body].whereType<String>().join(': ');
      if (text.isNotEmpty) _messages.add(text);
    });
  }

  Future<void> _register() async {
    try {
      final settings = await FirebaseMessaging.instance.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) await _save(token);
    } on Object catch (e) {
      // No Google Play services, no network, or 10 phones already: the app
      // still works, it just shows notifications inside the app only.
      debugPrint('Push not set up: $e');
    }
  }

  Future<void> _save(String token) async {
    if (_fb.auth.currentUser == null) return;
    try {
      await _fb.settingsDoc.set({
        'fcmTokens': FieldValue.arrayUnion([token]),
      }, SetOptions(merge: true));
    } on Object catch (e) {
      debugPrint('Push token not saved: $e');
    }
  }

  @override
  Future<void> forgetThisPhone() async {
    if (!_enabled || _fb.auth.currentUser == null) return;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) {
        await _fb.settingsDoc.set({
          'fcmTokens': FieldValue.arrayRemove([token]),
        }, SetOptions(merge: true));
      }
      await FirebaseMessaging.instance.deleteToken();
    } on Object catch (e) {
      debugPrint('Push token not removed: $e');
    }
  }
}
