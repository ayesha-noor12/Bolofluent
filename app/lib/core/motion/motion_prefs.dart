import 'package:flutter/widgets.dart';

/// One switch for every motion helper.
///
/// Motion is off when the phone has "remove animations" on (MediaQuery.disableAnimations)
/// or when tests set [BfMotion.enabled] to false (same idea as BfMascot.animate).
class BfMotion {
  BfMotion._();

  /// Tests set this to false so looping animations never keep the test busy.
  static bool enabled = true;

  /// Loops (shimmer, water, pulse) only run when this is true.
  static bool of(BuildContext context) =>
      enabled && !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
}
