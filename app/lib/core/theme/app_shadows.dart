import 'package:flutter/painting.dart';

import 'app_colors.dart';

/// Shadows. No Material elevation: soft lavender light only.
class AppShadows {
  AppShadows._();

  /// Purple at 12 %, blur 30, 12 px down. Cards, round buttons, inputs.
  static const List<BoxShadow> soft = [
    BoxShadow(color: AppColors.shadow, blurRadius: 30, offset: Offset(0, 12)),
  ];

  /// Things that float above the page: the navigation pill, sheets.
  static const List<BoxShadow> lifted = [
    BoxShadow(color: Color(0x331C1A24), blurRadius: 30, offset: Offset(0, 12)),
  ];

  /// A lavender glow around the "you are here" node, the record button, the orb.
  static const List<BoxShadow> glow = [
    BoxShadow(color: Color(0x667C5CFC), blurRadius: 28, spreadRadius: 2),
  ];
}
