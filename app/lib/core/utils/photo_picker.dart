import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

import '../widgets/cue_toast.dart';

/// Lets the player pick a profile photo from their gallery, shrunk to at most
/// 512 x 512 so it uploads fast and stays far under the 2 MB limit. Returns
/// null when they cancel. Uses the system photo picker, so the app needs no
/// storage permission.
Future<Uint8List?> pickProfilePhoto() async {
  try {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 85,
    );
    return file == null ? null : await file.readAsBytes();
  } on Object {
    showCueToast('Could not open your photos');
    return null;
  }
}
