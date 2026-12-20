import 'package:flutter/material.dart';

import '../motion/motion_prefs.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import 'bf_assets.dart';

/// Every illustration the app uses. Each one is a PNG in `assets/illustrations/NAME.png`.
/// Until the artwork is added, a soft lavender circle with an outlined icon is drawn instead,
/// so no screen ever shows a broken image.
enum Illo {
  onboardingLearn('onboarding_learn', Icons.route_outlined),
  onboardingSpeak('onboarding_speak', Icons.record_voice_over_outlined),
  onboardingGrow('onboarding_grow', Icons.trending_up_rounded),
  welcome('welcome', Icons.waving_hand_outlined),
  placement('placement', Icons.assignment_outlined),
  planReady('plan_ready', Icons.event_available_outlined),
  emptyWords('empty_words', Icons.menu_book_outlined),
  emptyHistory('empty_history', Icons.history_rounded),
  noInternet('no_internet', Icons.wifi_off_rounded),
  sessionExpired('session_expired', Icons.lock_clock_outlined),
  micDenied('mic_denied', Icons.mic_off_outlined),
  updateRequired('update_required', Icons.system_update_outlined),
  serverError('server_error', Icons.cloud_off_outlined),
  peersSafety('peers_safety', Icons.shield_outlined),
  peersMatch('peers_match', Icons.people_alt_outlined),
  peersNone('peers_none', Icons.person_search_outlined),
  aiSpeaking('ai_speaking', Icons.forum_outlined),
  pronunciation('pronunciation', Icons.graphic_eq_rounded),
  writing('writing', Icons.edit_note_rounded),
  checkpoint('checkpoint', Icons.flag_outlined),
  certificate('certificate', Icons.workspace_premium_outlined),
  achievements('achievements', Icons.emoji_events_outlined),
  deleteAccount('delete_account', Icons.person_remove_outlined),
  review('review', Icons.replay_rounded);

  const Illo(this.fileName, this.fallbackIcon);

  final String fileName;
  final IconData fallbackIcon;

  String get assetPath => 'assets/illustrations/$fileName.png';
}

/// A named illustration, or (with [BfIllustration.object]) a 3D picture of a thing from
/// `assets/images/3d/<key>.png`, e.g. apple.png, milk.png, spider.png, bus.png.
/// Missing file → a large soft lavender circle with a matching outlined icon.
class BfIllustration extends StatelessWidget {
  const BfIllustration(Illo this.illo, {super.key, this.size = 160, this.glow = false})
      : imageKey = null,
        icon = null,
        filePath = null,
        fallback = null;

  /// A 3D object picture for questions and words. [icon] is the fallback drawing
  /// (default: the icon [iconFor] picks for the key).
  const BfIllustration.object(String this.imageKey, {super.key, this.size = 220, this.icon, this.glow = true})
      : illo = null,
        filePath = null,
        fallback = null;

  /// Any bundled picture (e.g. a learner avatar) with its own drawn [fallback] for when the
  /// file is missing.
  const BfIllustration.file(String this.filePath, {super.key, this.size = 64, this.fallback, this.glow = false})
      : illo = null,
        imageKey = null,
        icon = null;

  final Illo? illo;
  final String? imageKey;
  final String? filePath;
  final Widget? fallback;
  final IconData? icon;
  final double size;
  /// A soft lavender glow behind the picture (question screens).
  final bool glow;

  /// File name stem for an answer word: "Ice cream!" → "ice_cream".
  static String keyFor(String word) => word
      .toLowerCase()
      .replaceAll(RegExp(r"[^a-z0-9\s_-]"), '')
      .trim()
      .replaceAll(RegExp(r'[\s-]+'), '_');

  static String objectPath(String key) => 'assets/images/3d/$key.png';

  /// A fitting outlined icon for common object words, a friendly default otherwise.
  static IconData iconFor(String key) {
    const map = <String, IconData>{
      'apple': Icons.apple, 'milk': Icons.local_drink_outlined, 'water': Icons.water_drop_outlined,
      'coffee': Icons.coffee_outlined, 'tea': Icons.emoji_food_beverage_outlined, 'bread': Icons.bakery_dining_outlined,
      'cake': Icons.cake_outlined, 'egg': Icons.egg_outlined, 'pizza': Icons.local_pizza_outlined,
      'bus': Icons.directions_bus_outlined, 'car': Icons.directions_car_outlined, 'train': Icons.train_outlined,
      'bike': Icons.pedal_bike_outlined, 'bicycle': Icons.pedal_bike_outlined, 'plane': Icons.flight_outlined,
      'boat': Icons.directions_boat_outlined, 'house': Icons.house_outlined, 'home': Icons.home_outlined,
      'school': Icons.school_outlined, 'book': Icons.menu_book_outlined, 'phone': Icons.phone_iphone_outlined,
      'computer': Icons.computer_outlined, 'dog': Icons.pets_outlined, 'cat': Icons.pets_outlined,
      'spider': Icons.bug_report_outlined, 'bird': Icons.flutter_dash_outlined, 'fish': Icons.set_meal_outlined,
      'sun': Icons.wb_sunny_outlined, 'rain': Icons.umbrella_outlined, 'umbrella': Icons.umbrella_outlined,
      'tree': Icons.park_outlined, 'flower': Icons.local_florist_outlined, 'family': Icons.family_restroom_outlined,
      'mother': Icons.face_3_outlined, 'father': Icons.face_6_outlined, 'brother': Icons.face_outlined,
      'sister': Icons.face_2_outlined, 'baby': Icons.child_care_outlined, 'doctor': Icons.medical_services_outlined,
      'shop': Icons.storefront_outlined, 'money': Icons.payments_outlined, 'clock': Icons.schedule_outlined,
      'music': Icons.music_note_outlined, 'ball': Icons.sports_soccer_outlined, 'shirt': Icons.checkroom_outlined,
      'shoes': Icons.ice_skating_outlined, 'key': Icons.key_outlined, 'bed': Icons.bed_outlined,
    };
    return map[key] ?? map[key.split('_').first] ?? Icons.lightbulb_outline_rounded;
  }

  String get _path => filePath ?? illo?.assetPath ?? objectPath(imageKey!);
  IconData get _fallbackIcon => illo?.fallbackIcon ?? icon ?? iconFor(imageKey ?? '');

  @override
  Widget build(BuildContext context) {
    final fallback = this.fallback ?? _Fallback(icon: _fallbackIcon, size: size);
    final has = BfAssets.has(_path);
    final Widget picture = has == false
        ? fallback
        : Image.asset(
            _path,
            width: size,
            height: size,
            fit: BoxFit.contain,
            frameBuilder: (context, child, frame, sync) => (frame == null && !sync) ? fallback : child,
            errorBuilder: (context, error, stack) => fallback,
          );
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: glow
            ? Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
                Positioned(
                  left: -size * 0.15,
                  right: -size * 0.15,
                  top: -size * 0.15,
                  bottom: -size * 0.15,
                  child: const _Glow(),
                ),
                picture,
              ])
            : picture,
      ),
    );
  }
}

/// Soft lavender glow behind a 3D picture; it breathes slowly when motion is on.
class _Glow extends StatefulWidget {
  const _Glow();

  @override
  State<_Glow> createState() => _GlowState();
}

class _GlowState extends State<_Glow> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: AppMotion.wave);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (BfMotion.of(context)) {
      if (!_controller.isAnimating) _controller.repeat(reverse: true);
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Transform.scale(
        scale: 0.95 + 0.07 * Curves.easeInOut.transform(_controller.value),
        child: const DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: [Color(0x99D9CBFF), Color(0x40C9B6FF), Color(0x00C9B6FF)], stops: [0, 0.55, 1]),
          ),
        ),
      ),
    );
  }
}

/// A large soft lavender circle, a smaller tint circle, a small accent dot and an outlined icon.
class _Fallback extends StatelessWidget {
  const _Fallback({required this.icon, required this.size});

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Stack(alignment: Alignment.center, children: [
      Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.surface, AppColors.tintSoft],
          ),
          boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 30, offset: Offset(0, 12))],
        ),
      ),
      Positioned(
        right: size * 0.1,
        top: size * 0.12,
        child: Container(
          width: size * 0.14,
          height: size * 0.14,
          decoration: BoxDecoration(color: AppColors.tint.withValues(alpha: 0.8), shape: BoxShape.circle),
        ),
      ),
      Container(
        width: size * 0.6,
        height: size * 0.6,
        decoration: const BoxDecoration(color: AppColors.tintSoft, shape: BoxShape.circle),
      ),
      Icon(icon, size: size * 0.32, color: AppColors.primary),
    ]);
  }
}
