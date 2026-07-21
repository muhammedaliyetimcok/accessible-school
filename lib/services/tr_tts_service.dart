import 'package:flutter_tts/flutter_tts.dart';

class TrTtsService {
  final FlutterTts _tts = FlutterTts();

  Future<void> init() async {
    await _tts.setLanguage("tr-TR");
    await _tts.awaitSpeakCompletion(true);
  }

  Future<void> speak(String message) async {
    await _tts.speak(message);
  }

  Future<void> stop() async {
    await _tts.stop();
  }
}
