import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/navigation/bf_routes.dart';
import '../../../core/theme/app_accents.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../data/peer_models.dart';
import '../data/peer_repository.dart';
import 'peer_end_screen.dart';
import 'report_user_screen.dart';

enum _ChatAction { report, block, end }

/// The chat room: conversation card on top, messages, a countdown, and a safety menu
/// (Report, Block, End). The session ends when time runs out or the learner taps End.
class PeerChatScreen extends StatefulWidget {
  const PeerChatScreen({super.key, required this.match, required this.repository});

  final PeerMatch match;
  final PeerRepository repository;

  @override
  State<PeerChatScreen> createState() => _PeerChatScreenState();
}

class _PeerChatScreenState extends State<PeerChatScreen> {
  final List<PeerMessage> _messages = [];
  final _input = TextEditingController();
  final _scroll = ScrollController();
  late Duration _left = Duration(minutes: widget.match.preferences.minutes);
  Timer? _clock;
  bool _partnerTyping = true;
  bool _partnerDone = false;
  bool _ending = false;
  int _myTurns = 0;

  PeerUser get _partner => widget.match.partner;
  String get _firstName => _partner.name.split(' ').first;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _left -= const Duration(seconds: 1));
      if (_left <= Duration.zero) _finish();
    });
    _opening();
  }

  @override
  void dispose() {
    _clock?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _opening() async {
    try {
      final text = await widget.repository.opening(widget.match);
      if (!mounted) return;
      setState(() {
        _messages.add(PeerMessage(fromMe: false, text: text));
        _partnerTyping = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _partnerTyping = false);
      showBfSnackBar(context, friendlyError(error));
    }
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _partnerTyping) return;
    _input.clear();
    final turn = _myTurns++;
    setState(() {
      _messages.add(PeerMessage(fromMe: true, text: text));
      _partnerTyping = !_partnerDone;
    });
    _scrollDown();
    if (_partnerDone) return;
    try {
      final reply = await widget.repository.partnerReply(widget.match, turn, text);
      if (!mounted) return;
      setState(() {
        _partnerTyping = false;
        if (reply == null) {
          _partnerDone = true;
        } else {
          _messages.add(PeerMessage(fromMe: false, text: reply));
        }
      });
      _scrollDown();
    } catch (error) {
      if (!mounted) return;
      setState(() => _partnerTyping = false);
      showBfSnackBar(context, friendlyError(error));
    }
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent, duration: AppMotion.base, curve: AppMotion.standard);
      }
    });
  }

  void _finish() {
    if (_ending) return;
    _ending = true;
    _clock?.cancel();
    final used = Duration(minutes: widget.match.preferences.minutes) - (_left.isNegative ? Duration.zero : _left);
    BfRoutes.fadeTo<void>(
      context,
      PeerEndScreen(stats: PeerSessionStats.from(widget.match, used, _messages), repository: widget.repository),
      replace: true,
    );
  }

  Future<void> _confirmEnd() async {
    final end = await showBfConfirm(context,
        title: 'End the talk?', message: 'You will see your report next.', confirmLabel: 'End talk', cancelLabel: 'Keep talking');
    if (end && mounted) _finish();
  }

  Future<void> _block() async {
    final ok = await showBfConfirm(
      context,
      title: 'Block $_firstName?',
      message: 'The talk ends now and you will never be matched again. $_firstName is not told.',
      confirmLabel: 'Block',
      danger: true,
      icon: Icons.block_rounded,
    );
    if (!ok || !mounted) return;
    try {
      await widget.repository.block(_partner);
      if (!mounted) return;
      _ending = true;
      _clock?.cancel();
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(SnackBar(content: Text('$_firstName is blocked.')));
    } catch (error) {
      if (mounted) showBfSnackBar(context, friendlyError(error));
    }
  }

  Future<void> _onAction(_ChatAction action) async {
    switch (action) {
      case _ChatAction.report:
        final reported = await BfRoutes.push<bool>(context, ReportUserScreen(user: _partner, repository: widget.repository));
        if (reported == true && mounted) {
          _ending = true;
          _clock?.cancel();
          Navigator.of(context).pop();
        }
      case _ChatAction.block:
        await _block();
      case _ChatAction.end:
        await _confirmEnd();
    }
  }

  @override
  Widget build(BuildContext context) {
    final prompts = widget.match.preferences.scenario.prompts;
    final card = _myTurns.clamp(0, prompts.length - 1);
    final left = _left.isNegative ? Duration.zero : _left;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmEnd();
      },
      child: Scaffold(
        body: Column(children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.md, AppSpacing.screen, 0),
              child: Row(children: [
                BfRoundIconButton(icon: Icons.close_rounded, tooltip: 'End talk', onPressed: _confirmEnd),
                const SizedBox(width: AppSpacing.sm),
                BfAvatar(name: _partner.name, size: 44),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_firstName, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.label),
                    Text(widget.match.preferences.partnerRole,
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption),
                  ]),
                ),
                PopupMenuButton<_ChatAction>(
                  tooltip: 'Safety and options',
                  onSelected: _onAction,
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: _ChatAction.report, child: ListTile(leading: Icon(Icons.flag_outlined), title: Text('Report'))),
                    PopupMenuItem(value: _ChatAction.block, child: ListTile(leading: Icon(Icons.block_rounded), title: Text('Block'))),
                    PopupMenuItem(value: _ChatAction.end, child: ListTile(leading: Icon(Icons.logout_rounded), title: Text('End talk'))),
                  ],
                  child: Container(
                    width: BfRoundIconButton.defaultSize,
                    height: BfRoundIconButton.defaultSize,
                    decoration: const BoxDecoration(color: AppColors.surface, shape: BoxShape.circle, boxShadow: AppShadows.soft),
                    child: const Icon(Icons.shield_outlined, color: AppColors.ink, size: 22),
                  ),
                ),
              ]),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          BfTimerPill(remaining: left),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.sm, AppSpacing.screen, 0),
            child: AnimatedSwitcher(
              duration: AppMotion.base,
              child: BfFeatureCard(
                key: ValueKey(card),
                icon: Icons.forum_rounded,
                accent: AppAccent.peers,
                heading: prompts[card],
                subtitle: 'Card ${card + 1} of ${prompts.length} · ${widget.match.preferences.myRole}',
              ),
            ),
          ),
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.all(AppSpacing.screen),
              children: [
                for (final m in _messages)
                  BfEntrance(
                    child: BfChatBubble(
                      text: m.text,
                      mine: m.fromMe,
                      listen: false,
                      leading: BfAvatar(name: _partner.name, size: 32),
                    ),
                  ),
                if (_partnerTyping)
                  Align(alignment: Alignment.centerLeft, child: BfTypingDots(leading: BfAvatar(name: _partner.name, size: 32))),
                if (_partnerDone)
                  BfToneBanner(
                    tone: BfTone.info,
                    title: '$_firstName has finished the role-play',
                    message: 'End the talk to see your 5-skill report.',
                  ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen,
                AppSpacing.md + MediaQuery.viewPaddingOf(context).bottom),
            child: _partnerDone
                ? BfPillButton(label: 'End talk & see report', onPressed: _finish)
                : BfPillInput(
                    hint: 'Type your answer',
                    controller: _input,
                    maxLength: 300,
                    onSend: (_) => _send(),
                  ),
          ),
        ]),
      ),
    );
  }
}
