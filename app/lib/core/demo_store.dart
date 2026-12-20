import 'package:flutter/foundation.dart';

import 'constants/skills.dart';

/// One thing the learner did in demo mode (shown in Progress → recent activity).
class DemoEvent {
  const DemoEvent({required this.title, required this.detail, required this.skill, required this.when, required this.xp});

  final String title;
  final String detail;
  final Skill skill;
  final DateTime when;
  final int xp;
}

/// The demo learner's live state, SHARED by every demo repository during one app run:
/// finishing a lesson, a quiz or a writing check adds XP, keeps the streak and logs activity,
/// so Home, Learn, Progress and Profile all show the same numbers.
///
/// It lives in memory only: it starts fresh on every app start (and in every test).
class DemoStore extends ChangeNotifier {
  DemoStore({DateTime Function()? now}) : now = now ?? DateTime.now;

  final DateTime Function() now;

  int xp = 1240;
  int streakDays = 6;
  bool practisedToday = false;
  int minutesToday = 0;
  int lessonsDone = 0;
  int quizzesPassed = 0;

  /// The CEFR band placement gave (null → A1, the start of the road).
  String? placementBand;

  final List<DemoEvent> events = [];

  /// Adds XP and minutes, starts today's streak day once, logs the activity, tells listeners.
  void record({required String title, required String detail, required Skill skill, required int xp, int minutes = 0}) {
    this.xp += xp;
    minutesToday += minutes;
    if (!practisedToday) {
      practisedToday = true;
      streakDays++;
    }
    events.insert(0, DemoEvent(title: title, detail: detail, skill: skill, when: now(), xp: xp));
    notifyListeners();
  }

  void setPlacementBand(String band) {
    placementBand = band;
    notifyListeners();
  }

  /// Any other change (e.g. a level-up) that screens should reload for.
  void touch() => notifyListeners();
}
