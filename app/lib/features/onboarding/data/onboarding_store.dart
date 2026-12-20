import 'dart:io';

/// Remembers whether this phone has already seen the 3 onboarding slides.
/// The app has no local-storage package, so the real store writes a tiny marker file
/// in the app's own temporary folder (cleared only when the user clears the app cache —
/// then the slides simply show once more).
abstract class OnboardingStore {
  Future<bool> seen();
  Future<void> markSeen();
}

class FileOnboardingStore implements OnboardingStore {
  FileOnboardingStore({Directory? folder}) : _folder = folder ?? Directory.systemTemp;

  final Directory _folder;
  static const String _fileName = 'bolo_fluent_onboarding_seen';

  File get _file => File('${_folder.path}${Platform.pathSeparator}$_fileName');

  @override
  Future<bool> seen() async {
    try {
      return await _file.exists();
    } on FileSystemException {
      return false;
    }
  }

  @override
  Future<void> markSeen() async {
    try {
      await _file.writeAsString('1', flush: true);
    } on FileSystemException {
      // Could not write: the slides will show again next time. Not worth bothering the learner.
    }
  }
}

/// In-memory store for tests.
class MemoryOnboardingStore implements OnboardingStore {
  MemoryOnboardingStore({this.wasSeen = false});

  bool wasSeen;

  @override
  Future<bool> seen() async => wasSeen;

  @override
  Future<void> markSeen() async => wasSeen = true;
}
