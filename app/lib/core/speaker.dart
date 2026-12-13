import 'package:flutter_tts/flutter_tts.dart';

/// Reads English words and sentences aloud using the phone's text-to-speech (SRDS 3.1.3: audio).
class Speaker {
  Speaker._();
  static final Speaker instance = Speaker._();

  final FlutterTts _tts = FlutterTts();
  bool _ready = false;

  Future<void> speak(String text) async {
    if (!_ready) {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.45);      // a little slower → clearer for learners
      _ready = true;
    }
    await _tts.stop();                     // stop any previous word first
    await _tts.speak(text);
  }
}