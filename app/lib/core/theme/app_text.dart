import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Typography: one family, Plus Jakarta Sans. Big, bold headings; nothing under 13 px.
class AppText {
  AppText._();

  static const String font = 'PlusJakartaSans';

  /// Specs give size + line height in pixels; Flutter wants height as a multiplier.
  static TextStyle _style(double size, double lineHeight, FontWeight weight,
          {double letterSpacing = 0, Color color = AppColors.ink}) =>
      TextStyle(
        fontFamily: font,
        fontSize: size,
        height: lineHeight / size,
        fontWeight: weight,
        letterSpacing: letterSpacing,
        color: color,
      );

  // ---- Headings ----
  /// Hero heading: purple, two lines, tight (use [hero] and keep it short).
  static final TextStyle hero =
      _style(32, 35, FontWeight.w700, letterSpacing: -0.8, color: AppColors.primary);
  static final TextStyle display = _style(32, 35, FontWeight.w700, letterSpacing: -0.8);
  static final TextStyle h1 = _style(28, 32, FontWeight.w700, letterSpacing: -0.6);
  /// Card and screen titles.
  static final TextStyle h2 = _style(24, 29, FontWeight.w600, letterSpacing: -0.4);
  static final TextStyle h3 = _style(18, 24, FontWeight.w600, letterSpacing: -0.2);

  /// The icon-tile card heading: one line next to the icon (19 px, bold).
  static final TextStyle cardHeading = _style(19, 24, FontWeight.w700, letterSpacing: -0.2);

  /// Big numbers on stat cards. Tabular figures so counting doesn't jiggle.
  static final TextStyle stat = _style(34, 38, FontWeight.w600, letterSpacing: -0.8)
      .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  /// A stat card's big number (30–34 px, extra bold).
  static final TextStyle cardValue = _style(32, 36, FontWeight.w800, letterSpacing: -0.6)
      .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  // ---- Body ----
  static final TextStyle bodyLg = _style(17, 25, FontWeight.w500);
  static final TextStyle body = _style(16, 24, FontWeight.w500, color: AppColors.inkMuted);
  static final TextStyle bodySm = _style(14, 20, FontWeight.w500, color: AppColors.inkMuted);

  // ---- Labels ----
  static final TextStyle button = _style(17, 22, FontWeight.w600);
  static final TextStyle label = _style(16, 21, FontWeight.w600);
  static final TextStyle labelSm = _style(13, 17, FontWeight.w600, letterSpacing: 0.1);
  static final TextStyle caption = _style(13, 17, FontWeight.w500, color: AppColors.inkMuted);
  /// Small section labels: write the text in capitals where it is used.
  static final TextStyle overline =
      _style(13, 16, FontWeight.w700, letterSpacing: 0.8, color: AppColors.inkMuted);

  /// Our styles mapped onto Flutter's names, so plain Material widgets match.
  static TextTheme get textTheme => TextTheme(
        displayLarge: display,
        displayMedium: display,
        displaySmall: stat,
        headlineLarge: h1,
        headlineMedium: h1,
        headlineSmall: h2,
        titleLarge: h2,
        titleMedium: h3,
        titleSmall: label,
        bodyLarge: bodyLg,
        bodyMedium: body,
        bodySmall: bodySm,
        labelLarge: button,
        labelMedium: labelSm,
        labelSmall: caption,
      );
}
