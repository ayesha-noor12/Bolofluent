import 'package:flutter/services.dart';

/// SRDS 3.1.4: block screenshots and screen recording during a quiz (Android FLAG_SECURE).
class ScreenProtection {
  static const MethodChannel _channel = MethodChannel('bolofluent/screen_protection');

  static Future<void> enable() => _call('enable');
  static Future<void> disable() => _call('disable');

  static Future<void> _call(String method) async {
    try {
      await _channel.invokeMethod<void>(method);
    } on MissingPluginException {
      // Tests / non-Android: no native side → nothing to do
    } on PlatformException {
      // Never crash the quiz because of protection
    }
  }
}