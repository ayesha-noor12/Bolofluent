import 'package:flutter/material.dart';

/// Bolo Fluent palette v4 "Airy lavender": one soft lavender family on a near-white page,
/// purple for actions, a dark pill for the navigation.
/// Screens use these role names, never hex codes.
///
/// The only colours outside the family are functional and always come with an icon and a word:
/// green = correct, rose = wrong (and amber for writing warnings).
class AppColors {
  AppColors._();

  // ---- Page ----
  static const Color background = Color(0xFFF7F4FF);
  static const Color backgroundTop = Color(0xFFE9E1FF);
  static const Color backgroundMiddle = Color(0xFFF3EEFF);
  static const Color backgroundBottom = Color(0xFFFCFBFF);
  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [backgroundTop, backgroundMiddle, backgroundBottom],
    stops: [0, 0.5, 1],
  );

  /// The two big, heavily blurred glows behind every page: top-right and middle-left.
  static const Color glow1 = Color(0xFFC9B6FF);        // top-right, 35 %
  static const Color glow2 = Color(0xFFD9CBFF);        // middle-left, 30 %

  // ---- Purple (actions, highlight cards) ----
  static const Color primary = Color(0xFF7C5CFC);
  static const Color primaryLight = Color(0xFF8F72FF);
  static const Color primaryPressed = Color(0xFF6A47F0);
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryLight, primaryPressed],
  );

  /// Purple that is safe for small text and icons on white (contrast > 4.5 : 1).
  static const Color accent = primaryPressed;

  // ---- Lavender fills ----
  static const Color tint = Color(0xFFD9CBFF);           // selected options, active fills
  static const Color tintSoft = Color(0xFFEFE9FF);       // chips, icon bubbles, tracks, pills
  static const Color mid = Color(0xFFB8A3FF);            // decorative fills (mascot body, charts)
  static const Color stripe = Color(0xFFF3EEFF);         // feature-card diagonal stripes

  // ---- Surfaces and text ----
  static const Color surface = Color(0xFFFFFFFF);        // cards, sheets, inputs
  static const Color ink = Color(0xFF1B1530);            // titles, main text
  static const Color inkMuted = Color(0xFF8A84A3);       // labels, secondary text
  static const Color divider = Color(0xFFECE6FB);
  static const Color outline = Color(0xFFE2D9FF);        // input and option borders

  /// Text and icons on purple (buttons, highlight cards, learner chat bubbles).
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onPrimaryMuted = Color(0xCCFFFFFF);
  /// Translucent white on purple (small round buttons, chips on the highlight card).
  static const Color onPrimaryGlass = Color(0x29FFFFFF);

  // ---- Navigation pill ----
  static const Color navDark = Color(0xFF1C1A24);
  static const Color navItem = Color(0xFF2B2833);
  static const Color onNav = Color(0xFFB9B4C9);

  /// Behind dialogs and warnings.
  static const Color scrim = Color(0x661B1530);

  // ---- Functional only ----
  static const Color success = Color(0xFF22B07D);        // correct (green)
  static const Color successBg = Color(0xFFE2F6EE);
  static const Color error = Color(0xFFF0506E);          // wrong / errors (rose)
  static const Color errorBg = Color(0xFFFDE8EC);
  static const Color warning = Color(0xFFB7791F);        // writing warnings only
  static const Color warningBg = Color(0xFFFBF1DE);

  static const Color correct = success;
  static const Color wrong = error;

  /// Mascot cheeks and tongue, confetti accents.
  static const Color blush = Color(0xFFF4A7C9);

  /// Shadow colour: purple at 12 %.
  static const Color shadow = Color(0x1F7C5CFC);

  // ---- Accents by meaning (icon tiles, chips, progress bars, chart series, matching
  // action buttons). Lavender stays the BRAND colour for primary buttons, the selected nav
  // item, links and focus rings — these are never used for that. Every "text" shade below
  // passes WCAG AA (4.5:1) for body text on white.
  static const Color writing = Color(0xFFFF7A59);
  static const Color writingTint = Color(0xFFFFE9E2);
  static const Color writingText = Color(0xFFC2410C);

  static const Color speaking = Color(0xFF3D9BFF);
  static const Color speakingTint = Color(0xFFE3F0FF);
  static const Color speakingText = Color(0xFF1D64C8);

  static const Color pronunciation = Color(0xFFFF6FA8);
  static const Color pronunciationTint = Color(0xFFFFE6F0);
  static const Color pronunciationText = Color(0xFFBE185D);

  /// Vocabulary, lessons progress and general "success" highlights (not the same role as the
  /// functional [success] green used for a correct quiz answer).
  static const Color mint = Color(0xFF1FBF94);
  static const Color mintTint = Color(0xFFDDF7EF);
  static const Color mintText = Color(0xFF047857);

  /// Streak, XP, rewards and challenges.
  static const Color reward = Color(0xFFFFB627);
  static const Color rewardTint = Color(0xFFFFF3D6);
  static const Color rewardText = Color(0xFFB45309);

  /// Peers and community.
  static const Color peers = Color(0xFF14B8A6);
  static const Color peersTint = Color(0xFFD5F5F1);
  static const Color peersText = Color(0xFF0F766E);

  // ---- Glassmorphism (BfGlassCard: feature cards and the auth form cards) ----
  static const Color glassFill = Color(0x8CFFFFFF);         // white 55 %: normal glass cards
  static const Color glassFillStrong = Color(0x80FFFFFF);   // white 50 %: auth form cards
  static const Color glassFillLite = Color(0xB3FFFFFF);     // white 70 %: no-blur (long lists)
  static const Color glassBorder = Color(0xB3FFFFFF);       // white 70 %: the 1 px edge
  static const Color glassShadow = Color(0x147C5CFC);       // purple 8 %, blur 24, y 8
  static const Color glassField = Color(0xE6FFFFFF);        // white 90 %: fields on glass cards

  // ---- CEFR levels: one lavender ramp, lightest (A1) to deepest (C1) ----
  static const Color _levelB1 = Color(0xFFB9A5FF);
  static const Color _levelC1 = Color(0xFF4B2FC9);

  static Color levelFill(String level) => switch (level) {
        'A1' => tintSoft,
        'A2' => tint,
        'B1' => _levelB1,
        'B2' => primary,
        _ => _levelC1,                      // C1
      };

  static Color levelText(String level) =>
      (level == 'B2' || level == 'C1') ? onPrimary : ink;
}
