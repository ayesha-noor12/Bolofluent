import 'package:flutter/material.dart';

import '../../../core/navigation/bf_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';

/// Full-screen system states. No internet and session expired also appear automatically
/// inside every BfFutureView; this screen shows them all (debug builds: Profile → Developer).
class SystemStateScreen extends StatelessWidget {
  const SystemStateScreen({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  static Widget noInternet({VoidCallback? onRetry}) => SystemStateScreen(
        title: 'No internet',
        child: BfSystemState(
          illo: Illo.noInternet,
          title: 'You are offline',
          message: 'Check Wi-Fi or mobile data, then try again. Your progress is safe.',
          actionLabel: 'Try again',
          onAction: onRetry,
        ),
      );

  static Widget sessionExpired({VoidCallback? onLogin}) => SystemStateScreen(
        title: 'Session expired',
        child: BfSystemState(
          illo: Illo.sessionExpired,
          title: 'Please log in again',
          message: 'For your safety you were logged out after a long time away.',
          actionLabel: 'Log in',
          onAction: onLogin,
        ),
      );

  static Widget micDenied({VoidCallback? onRetry, VoidCallback? onType}) => SystemStateScreen(
        title: 'Microphone',
        child: BfSystemState(
          illo: Illo.micDenied,
          title: 'Microphone is off',
          message: 'To practise speaking, allow the microphone: Settings → Apps → Bolo Fluent → Permissions → Microphone.',
          actionLabel: 'I allowed it',
          onAction: onRetry,
          secondaryLabel: 'Practise writing instead',
          onSecondary: onType,
        ),
      );

  static Widget updateRequired({VoidCallback? onCheck}) => SystemStateScreen(
        title: 'Update',
        child: BfSystemState(
          illo: Illo.updateRequired,
          title: 'Time to update',
          message: 'This version is too old to talk to our server. Update Bolo Fluent from the Play Store to continue.',
          actionLabel: 'Check again',
          onAction: onCheck,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: bfAppBar(context, title: title), body: child);
  }
}

/// Gallery of every state, for the demo and the viva (debug builds only).
class SystemStatesScreen extends StatelessWidget {
  const SystemStatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void back() => Navigator.of(context).maybePop();
    final items = <(IconData, String, Widget Function())>[
      (Icons.wifi_off_rounded, 'No internet', () => SystemStateScreen.noInternet(onRetry: back)),
      (Icons.lock_clock_outlined, 'Session expired', () => SystemStateScreen.sessionExpired(onLogin: back)),
      (Icons.mic_off_outlined, 'Microphone denied', () => SystemStateScreen.micDenied(onRetry: back, onType: back)),
      (Icons.system_update_outlined, 'Update required', () => SystemStateScreen.updateRequired(onCheck: back)),
      (Icons.inbox_outlined, 'Empty', () => const SystemStateScreen(
            title: 'Empty',
            child: BfEmptyState(title: 'Nothing here yet', message: 'When you practise, your items appear here.'),
          )),
      (Icons.hourglass_empty_rounded, 'Loading skeleton', () => const SystemStateScreen(title: 'Loading', child: BfSkeletonList())),
      (Icons.error_outline_rounded, 'Error', () => SystemStateScreen(
            title: 'Error',
            child: BfErrorState(message: 'Something went wrong. Please try again.', onRetry: back),
          )),
    ];
    return Scaffold(
      appBar: bfAppBar(context, title: 'System states'),
      body: ListView.separated(
        padding: const EdgeInsets.all(AppSpacing.screen),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.xs),
        itemBuilder: (context, i) {
          final (icon, label, build) = items[i];
          return BfCard(
            padding: EdgeInsets.zero,
            child: BfListTile(icon: icon, title: label, onTap: () => BfRoutes.push(context, build())),
          );
        },
      ),
    );
  }
}
