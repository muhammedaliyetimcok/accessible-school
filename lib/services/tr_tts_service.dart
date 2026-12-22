import 'package:flutter_tts/flutter_tts.dart';

class TrTtsService {
  final FlutterTts _tts = FlutterTts();
  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    try {
      await _tts.setLanguage('tr-TR');
      await _tts.awaitSpeakCompletion(true);
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  Future<void> speak(String message) async {
    if (message.trim().isEmpty) return;
    await init();
    if (!_ready) return;
    try {
      await _tts.speak(message);
    } catch (_) {}
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
