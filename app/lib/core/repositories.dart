import '../features/auth/data/auth_actions.dart';
import '../features/auth/data/auth_service.dart';
import '../features/learning/data/word_bank.dart';
import '../features/learning/demo_learning_repository.dart';
import '../features/learning/learning_repository.dart';
import '../features/notifications/data/notifications_repository.dart';
import '../features/peers/data/peer_repository.dart';
import '../features/placement/data/demo_placement_repository.dart';
import '../features/placement/data/placement_repository.dart';
import '../features/profile/data/settings_repository.dart';
import '../features/progress/data/demo_progress_repository.dart';
import '../features/progress/data/progress_repository.dart';
import '../features/pronunciation/data/pronunciation_repository.dart';
import '../features/quiz/demo_quiz_repository.dart';
import '../features/quiz/quiz_repository.dart';
import '../features/speaking/data/speaking_repository.dart';
import '../features/writing/demo_writing_repository.dart';
import '../features/writing/writing_repository.dart';
import 'config.dart';
import 'demo_store.dart';

/// The demo learner for one app run: one [DemoStore] shared by every demo repository,
/// so a finished lesson shows up on Home, the journey map and Progress at once.
class _DemoSet {
  final DemoStore store = DemoStore();
  late final DemoLearningRepository learning = DemoLearningRepository(store: store);
  late final DemoQuizRepository quiz = DemoQuizRepository(learning);
  late final DemoWritingRepository writing = DemoWritingRepository(store: store);
  late final DemoProgressRepository progress = DemoProgressRepository(store: store);
  late final DemoSettingsRepository settings = DemoSettingsRepository();
  late final DemoPeerRepository peers = DemoPeerRepository();
  late final DemoPronunciationRepository pronunciation = DemoPronunciationRepository();
  late final DemoSpeakingRepository speaking = DemoSpeakingRepository();
  late final DemoWordBankRepository wordBank = DemoWordBankRepository();
  late final DemoNotificationsRepository notifications = DemoNotificationsRepository();
}

/// THE one place where the app's repositories are created (the "composition root").
///
/// - Auth is ALWAYS the real Supabase [AuthService] (sign up, codes, login, Google, session).
/// - Every module that would call the FastAPI backend uses its Demo repository while
///   [useBackend] is false (the default), and its Api repository with
///   `--dart-define=USE_BACKEND=true`. Modules without a backend API yet stay on demo data.
///
/// Screens never pick a data source themselves: they call these (or take one in tests).
class Repositories {
  Repositories._();

  static _DemoSet? _demo;
  static _DemoSet get _d => _demo ??= _DemoSet();

  /// The shared demo state (Home and Progress listen to it to refresh).
  static DemoStore get demoStore => _d.store;

  /// Throws the demo learner away: the next call starts fresh. Tests call this in setUp,
  /// so demo state never leaks from one test to another.
  static void resetDemo() => _demo = null;

  static AuthActions auth() => AuthService.instance;

  static LearningRepository learning() {
    if (useBackend) return ApiLearningRepository();
    _seedBandFromProfile();
    return _d.learning;
  }

  static QuizRepository quiz() => useBackend ? ApiQuizRepository() : _d.quiz;

  static WritingRepository writing() => useBackend ? ApiWritingRepository() : _d.writing;

  /// Placement is scored on the phone in both modes; in demo mode it also sets the demo level.
  static PlacementRepository placement() => DemoPlacementRepository(store: useBackend ? null : _d.store);

  // No backend API for these yet: demo data in both modes.
  static ProgressRepository progress() => _d.progress;
  static SettingsRepository settings() => _d.settings;
  static PeerRepository peers() => _d.peers;
  static PronunciationRepository pronunciation() => _d.pronunciation;
  static SpeakingRepository speaking() => _d.speaking;
  static WordBankRepository wordBank() => _d.wordBank;
  static DemoNotificationsRepository notifications() => _d.notifications;

  /// After a restart the demo store is empty, but the placement band is still in the Supabase
  /// profile (user_metadata), so the demo road starts at the learner's real band.
  static void _seedBandFromProfile() {
    final store = _d.store;
    if (store.placementBand != null) return;
    try {
      final band = AuthService.instance.profileData['placement_band'];
      if (band is String && band.isNotEmpty) store.placementBand = band;
    } catch (_) {
      // Supabase not set up (tests) → stay at A1.
    }
  }
}
