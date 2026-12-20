import '../../../core/repositories.dart';

/// App preferences (not part of the learner's Supabase profile).
class AppSettings {
  const AppSettings({
    this.reminders = true,
    this.reminderHour = 19,
    this.sounds = true,
    this.reduceMotion = false,
    this.shareUsage = true,
    this.showOnLeaderboard = true,
  });

  final bool reminders;
  final int reminderHour;          // 0..23
  final bool sounds;
  final bool reduceMotion;
  final bool shareUsage;
  final bool showOnLeaderboard;

  AppSettings copyWith({
    bool? reminders,
    int? reminderHour,
    bool? sounds,
    bool? reduceMotion,
    bool? shareUsage,
    bool? showOnLeaderboard,
  }) =>
      AppSettings(
        reminders: reminders ?? this.reminders,
        reminderHour: reminderHour ?? this.reminderHour,
        sounds: sounds ?? this.sounds,
        reduceMotion: reduceMotion ?? this.reduceMotion,
        shareUsage: shareUsage ?? this.shareUsage,
        showOnLeaderboard: showOnLeaderboard ?? this.showOnLeaderboard,
      );

  /// "7:00 PM"
  static String hourLabel(int hour) {
    final h = hour % 12 == 0 ? 12 : hour % 12;
    return '$h:00 ${hour < 12 ? 'AM' : 'PM'}';
  }
}

/// Settings and account requests. The demo keeps settings in memory and accepts requests.
abstract class SettingsRepository {
  Future<AppSettings> load();
  Future<void> save(AppSettings settings);
  Future<void> requestDataExport();
  Future<void> requestAccountDeletion(String? reason);
}

class DemoSettingsRepository implements SettingsRepository {
  DemoSettingsRepository({this.delay = const Duration(milliseconds: 300)});

  final Duration delay;
  AppSettings _settings = const AppSettings();
  bool deletionRequested = false;

  @override
  Future<AppSettings> load() async {
    await Future<void>.delayed(delay);
    return _settings;
  }

  @override
  Future<void> save(AppSettings settings) async {
    await Future<void>.delayed(delay ~/ 2);
    _settings = settings;
  }

  @override
  Future<void> requestDataExport() => Future<void>.delayed(delay);

  @override
  Future<void> requestAccountDeletion(String? reason) async {
    await Future<void>.delayed(delay * 2);
    deletionRequested = true;
  }
}

/// The app's settings repository (chosen in [Repositories]; no backend API → demo).
SettingsRepository settingsRepository() => Repositories.settings();
