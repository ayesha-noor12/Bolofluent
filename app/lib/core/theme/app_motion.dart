import 'package:flutter/animation.dart';

/// Animation durations, curves and small motion values (UI_SPEC §2.6). No magic numbers in widgets.
class AppMotion {
  AppMotion._();

  static const Duration instant = Duration(milliseconds: 100);   // button press
  static const Duration fast = Duration(milliseconds: 180);      // small fades, focus
  static const Duration base = Duration(milliseconds: 260);      // most transitions
  static const Duration slow = Duration(milliseconds: 400);      // pages, progress
  static const Duration mascot = Duration(milliseconds: 600);
  static const Duration celebrate = Duration(milliseconds: 900);

  /// Delay between list items when they enter one after another.
  static const Duration stagger = Duration(milliseconds: 50);

  static const Curve standard = Curves.easeOutCubic;   // things entering/changing
  static const Curve exit = Curves.easeInCubic;        // things leaving
  static const Curve pop = Curves.easeOutBack;         // badges, ticks (small overshoot)

  /// Button press: shrink a little and fade a little.
  static const double pressScale = 0.97;
  static const double pressOpacity = 0.9;

  /// Entrance slide distances in logical pixels.
  static const double pageSlide = 24;
  static const double itemSlide = 16;

  // ---- v3 motion helpers (lib/core/motion) ----
  static const Curve spring = Curves.elasticOut;                 // playful settle (mascot landing)
  static const Curve arc = Curves.easeInOutCubic;                // mascot jump along the road
  static const Duration countUp = Duration(milliseconds: 1100);  // numbers counting up
  static const Duration shimmer = Duration(milliseconds: 1400);  // skeleton sweep (loops)
  static const Duration wave = Duration(milliseconds: 3200);     // water surface (loops)
  static const Duration pulse = Duration(milliseconds: 1600);    // "you are here" glow (loops)
  static const Duration confetti = Duration(milliseconds: 2200);
  static const Duration jump = Duration(milliseconds: 900);      // mascot hop between nodes
  static const Duration reveal = Duration(milliseconds: 700);    // result reveals
  static const Duration typing = Duration(milliseconds: 90);     // word-by-word transcript

  /// Squash and stretch for the jumping mascot.
  static const double squash = 0.18;
  /// Background layers move slower than the content (0 = fixed, 1 = with content).
  static const double parallaxFar = 0.3;
  static const double parallaxNear = 0.6;
}
