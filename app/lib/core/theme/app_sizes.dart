/// Sizes for the icon-tile card layout and the drawer (UI spec: large, readable cards).
class AppSizes {
  AppSizes._();

  // ---- Icon tile (every card's icon + heading row) ----
  static const double tile = 48;
  static const double tileRadius = 14;
  static const double tileIcon = 27;          // 26–28 px
  static const double rowIcon = 26;           // icon inside a list row (no tile)

  // ---- Cards ----
  static const double cardRadius = 23;        // 22–24 px
  static const double cardMinHeight = 110;

  // ---- Tap targets ----
  static const double minTap = 48;

  // ---- Drawer ----
  static const double drawerWidthMax = 320;
  static const double drawerWidthFraction = 0.8;
  static const double drawerItemHeight = 56;
  static const double drawerLogoHeight = 30;  // 28–32 px

  // ---- App bar (every main tab) ----
  /// Logo height on a comfortable (≥412 px wide) screen.
  static const double headerLogoHeight = 42;  // 40–44 px
  /// Logo height floor on very narrow (≤320 px wide) screens, so it never overflows.
  static const double headerLogoMinHeight = 34;
  /// Width below which the logo starts shrinking toward [headerLogoMinHeight].
  static const double headerLogoShrinkAt = 320;
  /// Width at or above which the logo uses the full [headerLogoHeight].
  static const double headerLogoFullAt = 412;
  /// The ☰ drawer button: a touch target slightly smaller than other round buttons,
  /// balanced with the logo's height.
  static const double headerMenuButton = 48;
  static const double headerMenuIcon = 25;    // 24–26 px
  static const double statCardTile = 54;      // 52–56 px
  static const double statCardTileIcon = 29;  // 28–30 px

  /// Reserved height for the Learn tab's floating lesson-completion progress card
  /// (generous: its content is a single line + progress bar + caption).
  static const double floatingCardHeight = 112;
}
