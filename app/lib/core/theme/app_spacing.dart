/// 8-point spacing grid (with 4 for hairline gaps).
class AppSpacing {
  AppSpacing._();

  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 40;
  static const double huge = 48;

  /// Left/right margin of every screen.
  static const double screen = xl;
  /// Gap between form fields.
  static const double field = md;
  /// Equal vertical rhythm between blocks.
  static const double section = xl;
  /// Minimum padding inside a card.
  static const double card = lg;

  /// Bottom space for scrolling tab screens, so the floating nav never hides the last item:
  /// pill height 72 + its 16 px gap to the screen edge + 24 px breathing room.
  /// Add MediaQuery.viewPaddingOf(context).bottom for phones with a gesture bar.
  static const double navClearance = 112;
}
