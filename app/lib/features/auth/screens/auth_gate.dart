import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/navigation/app_navigator.dart';
import '../../../core/theme/app_motion.dart';
import '../../onboarding/data/onboarding_store.dart';
import '../../onboarding/screens/onboarding_screen.dart';
import '../../onboarding/screens/splash_screen.dart';
import '../../setup/screens/goal_screen.dart';
import '../../shell/screens/app_shell.dart';
import '../data/auth_actions.dart';
import '../data/auth_route.dart';
import '../data/auth_service.dart';
import 'login_screen.dart';

/// The first route of the app (UI_SPEC §5):
/// Splash → Onboarding (first launch, logged out) → Log in, or Setup (setup not done), or AppShell.
/// Later launches with onboarding already seen go straight to Log in.
///
/// On every login or logout it also closes all pushed screens (Login, Verify code, a lesson …),
/// so the right root screen is visible and nothing old stays on top of it.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key, this.onboardingStore});

  /// Tests pass a memory store; the app uses a small marker file.
  final OnboardingStore? onboardingStore;

  /// The root screen for a logged-out learner: the onboarding slides on first launch, Log in
  /// once they have been seen (Skip and "Get started" call [onDone], which leads to Log in).
  static Widget loggedOutScreen({
    required bool onboardingSeen,
    required OnboardingStore store,
    required VoidCallback onDone,
    AuthActions? auth,
  }) {
    if (!onboardingSeen) {
      return OnboardingScreen(key: const ValueKey('onboarding'), store: store, onDone: onDone);
    }
    return LoginScreen(key: const ValueKey('login'), auth: auth);
  }

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final OnboardingStore _store = widget.onboardingStore ?? FileOnboardingStore();
  bool _splashFinished = false;   // the splash played its timeline and its exit
  bool _checked = false;          // the onboarding marker has been read
  bool get _splashDone => _splashFinished && _checked;
  bool _onboardingSeen = true;
  late final Future<void> _startupCheck;
  StreamSubscription<AuthState>? _authChanges;

  @override
  void initState() {
    super.initState();
    // Supabase restores the saved session during initialize(), so it is ready when the splash ends.
    _startupCheck = _store.seen().then((seen) {
      if (mounted) setState(() => _onboardingSeen = seen);
    }, onError: (Object _) {}).whenComplete(() {
      if (mounted) setState(() => _checked = true);     // also after a read error: never stuck on the splash
    });
    _authChanges = AuthService.instance.changes.listen(_onAuthChange);
  }

  @override
  void dispose() {
    _authChanges?.cancel();
    super.dispose();
  }

  void _onAuthChange(AuthState state) {
    // Only a real login or logout resets the navigation. NOT passwordRecovery: the reset code
    // also logs the learner in, but the Reset screen must stay open to save the new password
    // (its "Password updated" screen goes back to the first route itself).
    if (state.event == AuthChangeEvent.signedIn || state.event == AuthChangeEvent.signedOut) {
      appNavigatorKey.currentState?.popUntil((route) => route.isFirst);
    }
    // Session or profile may have changed (e.g. "userUpdated" after setup_done) → pick the root again.
    if (mounted) setState(() {});
  }

  Widget _rootScreen() {
    if (!_splashDone) {
      // The splash leaves only after its timeline AND this start-up check have finished.
      return SplashScreen(
        key: const ValueKey('splash'),
        ready: _startupCheck,
        onFinished: () {
          if (mounted) setState(() => _splashFinished = true);
        },
      );
    }
    final auth = AuthService.instance;
    return switch (routeFor(hasSession: auth.session != null, profileData: auth.profileData)) {
      AuthRoute.loggedOut => AuthGate.loggedOutScreen(
          onboardingSeen: _onboardingSeen,
          store: _store,
          onDone: () => setState(() => _onboardingSeen = true),
        ),
      AuthRoute.setup => const GoalScreen(key: ValueKey('setup')),       // first-time setup
      AuthRoute.shell => const AppShell(key: ValueKey('shell')),
    };
  }

  @override
  Widget build(BuildContext context) {
    // Fades between splash, onboarding, log in and the app when the root screen changes.
    return AnimatedSwitcher(
      duration: AppMotion.slow,
      switchInCurve: AppMotion.standard,
      switchOutCurve: AppMotion.exit,
      child: _rootScreen(),
    );
  }
}
