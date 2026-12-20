import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_text.dart';
import 'auth_kit.dart';

/// "Resend code" that is only available every 60 seconds.
/// The countdown starts when the screen opens (a code was just sent) and after every resend.
class ResendCodeButton extends StatefulWidget {
  const ResendCodeButton({super.key, required this.onResend, this.enabled = true});

  /// Sends a new code. The screen shows the success/error message.
  final Future<void> Function() onResend;
  final bool enabled;

  static const int waitSeconds = 60;

  @override
  State<ResendCodeButton> createState() => _ResendCodeButtonState();
}

class _ResendCodeButtonState extends State<ResendCodeButton> {
  Timer? _timer;
  int _left = ResendCodeButton.waitSeconds;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    _left = ResendCodeButton.waitSeconds;      // callers rebuild (initState builds anyway)
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() => _left--);
      if (_left <= 0) timer.cancel();
    });
  }

  Future<void> _resend() async {
    setState(() => _sending = true);
    await widget.onResend();
    if (!mounted) return;
    setState(() {
      _sending = false;
      _startCountdown();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_left > 0) {
      final seconds = _left.toString().padLeft(2, '0');
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text('Resend code in 0:$seconds',
              style: AppText.bodySm.copyWith(fontSize: 14, color: AuthColors.placeholder)),
        ),
      );
    }
    return Center(
      child: AuthTextLink(
        label: _sending ? 'Sending…' : 'Resend code',
        onTap: widget.enabled && !_sending ? _resend : null,
      ),
    );
  }
}
