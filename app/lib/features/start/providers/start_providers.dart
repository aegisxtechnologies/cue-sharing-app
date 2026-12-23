import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/state_holder.dart';
import '../../../core/widgets/cue_toast.dart';
import '../../../data/firebase/firebase_bootstrap.dart' show kUseFirebase;
import '../../../data/models/person.dart';
import '../../../data/providers.dart';

// The phone and code fields live in `data/providers.dart` because signing out
// (in Profile) clears them too.
export '../../../data/providers.dart' show otpCodeProvider, phoneProvider;

@immutable
class Registration {
  const Registration({
    this.name = 'Abdullah Khan',
    this.handle = 'abdullah',
    this.city = 'Karachi',
    this.startingRating,
    this.photoBytes,
  });

  final String name;
  final String handle;
  final String city;
  final StartingRating? startingRating;

  /// The photo picked during setup. It is uploaded once the profile exists.
  final Uint8List? photoBytes;

  Registration copyWith({
    String? name,
    String? handle,
    String? city,
    StartingRating? startingRating,
    Uint8List? photoBytes,
  }) {
    return Registration(
      name: name ?? this.name,
      handle: handle ?? this.handle,
      city: city ?? this.city,
      startingRating: startingRating ?? this.startingRating,
      photoBytes: photoBytes ?? this.photoBytes,
    );
  }
}

/// What the player typed on "Your profile". The sample name and username are
/// only for the offline sample data: a real account starts blank.
final registrationProvider = holder<Registration>(
  kUseFirebase
      ? const Registration(name: '', handle: '', city: 'Karachi')
      : const Registration(),
);

/// Club ids ticked on "Where do you play?". Crystal Cue Club starts ticked.
final pickedClubsProvider = holder<Set<String>>({'1'});

class StartActions {
  StartActions(this._ref);

  final Ref _ref;

  /// Returns true when the player signed in with Google.
  Future<bool> signInWithGoogle() {
    return _ref.read(authRepositoryProvider).signInWithGoogle();
  }

  /// Testing against the local emulators only (see the welcome screen).
  Future<bool> signInAsTestPlayer(String name) {
    return _ref.read(authRepositoryProvider).signInAsTestPlayer(name);
  }

  Future<void> sendOtp() async {
    await _ref.read(authRepositoryProvider).sendOtp(_ref.read(phoneProvider));
  }

  /// Returns true when the code was right.
  Future<bool> verify() async {
    return _ref
        .read(authRepositoryProvider)
        .verifyOtp(_ref.read(otpCodeProvider));
  }

  Future<void> sendRequest(String personId) async {
    await _ref.read(friendsRepositoryProvider).sendRequest(personId);
    _ref.refreshAllData();
  }

  /// Saves the profile and the picked clubs. Called by "Done".
  Future<void> finishOnboarding() async {
    final reg = _ref.read(registrationProvider);
    await _ref
        .read(profileRepositoryProvider)
        .updateMe(
          name: reg.name,
          handle: reg.handle,
          city: reg.city,
          startingRating: reg.startingRating,
        );

    // A photo is nice to have: if it fails, the profile is still made.
    final photo = reg.photoBytes;
    if (photo != null) {
      try {
        await _ref.read(profileRepositoryProvider).setPhoto(photo);
      } on Object catch (e) {
        showCueToast(e.toString());
      }
    }

    final picked = _ref.read(pickedClubsProvider);
    final clubs = await _ref.read(clubsProvider.future);
    final clubsRepo = _ref.read(clubsRepositoryProvider);
    for (final club in clubs) {
      if (picked.contains(club.id) && !club.joined) {
        await clubsRepo.toggleJoin(club.id);
      }
    }
    _ref.refreshAllData();
  }
}

final startActionsProvider = Provider<StartActions>(StartActions.new);
