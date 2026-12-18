import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The photos this run has cleared for upload (SAFE-05). A photo the account
/// has confirmed — owning it or being allowed to use it, and letting the
/// service have it to generate a character from — is not asked about again
/// while the app runs: the same photo resubmitted, re-created or saved does
/// not re-open the confirmation. Nothing here is persisted: a fresh run asks
/// anew, and a newly picked photo (its own device copy, so its own path) is a
/// new photo to clear.
final uploadConsentProvider = NotifierProvider<UploadConsent, Set<String>>(
  UploadConsent.new,
);

class UploadConsent extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  /// Whether this photo needs no confirmation before an upload. A character
  /// without a photo uploads nothing, so an empty path needs none either.
  bool covers(String imagePath) =>
      imagePath.isEmpty || state.contains(imagePath);

  /// Records that the account cleared this photo for upload and generation.
  void grant(String imagePath) {
    if (imagePath.isEmpty || state.contains(imagePath)) return;
    state = {...state, imagePath};
  }
}
