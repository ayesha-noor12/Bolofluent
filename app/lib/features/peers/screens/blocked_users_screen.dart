import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../data/peer_models.dart';
import '../data/peer_repository.dart';

/// People the learner blocked; they are never matched again. Unblock asks first.
class BlockedUsersScreen extends StatefulWidget {
  const BlockedUsersScreen({super.key, this.repository});

  final PeerRepository? repository;

  @override
  State<BlockedUsersScreen> createState() => _BlockedUsersScreenState();
}

class _BlockedUsersScreenState extends State<BlockedUsersScreen> {
  late final PeerRepository _repository = widget.repository ?? peerRepository();
  late Future<List<PeerUser>> _future = _repository.blocked();

  void _reload() {
    final next = _repository.blocked();
    setState(() {
      _future = next;
    });
  }

  Future<void> _unblock(PeerUser user) async {
    final ok = await showBfConfirm(context,
        title: 'Unblock ${user.name}?', message: 'You could be matched with them again.', confirmLabel: 'Unblock');
    if (!ok) return;
    try {
      await _repository.unblock(user.id);
      if (!mounted) return;
      showBfSnackBar(context, '${user.name} is unblocked.', success: true);
      _reload();
    } catch (error) {
      if (mounted) showBfSnackBar(context, friendlyError(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bfAppBar(context, title: 'Blocked users'),
      body: BfFutureView<List<PeerUser>>(
        future: _future,
        onRetry: _reload,
        isEmpty: (u) => u.isEmpty,
        emptyTitle: 'No one is blocked',
        emptyMessage: 'If someone makes you uncomfortable, block them from the chat menu.',
        builder: (context, users) => ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.screen),
          itemCount: users.length,
          separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.xs),
          itemBuilder: (context, i) {
            final u = users[i];
            return BfCard(
              child: Row(children: [
                BfAvatar(name: u.name),
                const SizedBox(width: AppSpacing.sm),
                // Name as the title, city underneath (BfKeyValue would turn the name into a small caps label).
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(u.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.h3),
                    Text(u.city, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: AppText.bodySm.copyWith(color: AppColors.inkMuted)),
                  ]),
                ),
                const SizedBox(width: AppSpacing.xs),
                BfPillButton(label: 'Unblock', expand: false, variant: BfPillVariant.outline, onPressed: () => _unblock(u)),
              ]),
            );
          },
        ),
      ),
    );
  }
}
