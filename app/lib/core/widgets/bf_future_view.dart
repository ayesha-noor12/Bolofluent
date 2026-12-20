import 'package:flutter/material.dart';

import '../api_client.dart';
import '../motion/bf_shimmer.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import 'bf_illustration.dart';
import 'bf_states.dart';
import 'bf_system_state.dart';

/// A friendly sentence for any error: server/demo messages are already friendly, anything else is not shown.
String friendlyError(Object? error) =>
    error is ApiException ? error.message : 'Something went wrong. Please try again.';

/// Loading → skeleton, error → no-internet / session-expired / sad mascot + Try again, empty → sleeping mascot, data → [builder].
/// Every data screen uses this, so loading/empty/error look the same everywhere.
class BfFutureView<T> extends StatelessWidget {
  const BfFutureView({
    super.key,
    required this.future,
    required this.builder,
    required this.onRetry,
    this.isEmpty,
    this.emptyTitle = 'Nothing here yet',
    this.emptyMessage = '',
    this.emptyActionLabel,
    this.onEmptyAction,
    this.loading,
  });

  final Future<T> future;
  final Widget Function(BuildContext context, T data) builder;
  final VoidCallback onRetry;
  final bool Function(T data)? isEmpty;
  final String emptyTitle;
  final String emptyMessage;
  final String? emptyActionLabel;
  final VoidCallback? onEmptyAction;
  /// Custom skeleton; default is a list of grey cards.
  final Widget? loading;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return loading ?? const BfSkeletonList();
        }
        if (snapshot.hasError) {
          return switch (classifyError(snapshot.error)) {
            BfProblem.offline => BfSystemState(
                illo: Illo.noInternet,
                title: 'No internet',
                message: friendlyError(snapshot.error),
                actionLabel: 'Try again',
                onAction: onRetry,
              ),
            // ApiClient has already logged out, so AuthGate is moving to Login.
            BfProblem.sessionExpired => BfSystemState(
                illo: Illo.sessionExpired,
                title: 'Session expired',
                message: friendlyError(snapshot.error),
              ),
            BfProblem.other => BfErrorState(message: friendlyError(snapshot.error), onRetry: onRetry),
          };
        }
        final data = snapshot.data as T;
        if (isEmpty?.call(data) ?? false) {
          return BfEmptyState(
            title: emptyTitle,
            message: emptyMessage,
            actionLabel: emptyActionLabel,
            onAction: onEmptyAction,
          );
        }
        return builder(context, data);
      },
    );
  }
}

/// Skeleton of a list of cards (shimmering).
class BfSkeletonList extends StatelessWidget {
  const BfSkeletonList({super.key, this.items = 4, this.itemHeight = 76, this.header = true});

  final int items;
  final double itemHeight;
  final bool header;

  @override
  Widget build(BuildContext context) {
    return BfShimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.screen),
        children: [
          if (header) ...[
            const BfSkeletonBox(width: 160, height: 24),
            const SizedBox(height: AppSpacing.md),
          ],
          for (var i = 0; i < items; i++) ...[
            BfSkeletonBox(height: itemHeight, radius: AppRadius.lg),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ),
    );
  }
}
