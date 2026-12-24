import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:url_launcher/url_launcher.dart';
import '../services/tr_tts_service.dart';

Uri walkingDirections(String destination) => Uri.https('www.google.com', '/maps/dir/', {
  'api': '1',
  'destination': destination.trim(),
  'travelmode': 'walking',
});

class ActiveNavigationScreen extends StatefulWidget {
  const ActiveNavigationScreen({super.key});

  @override
  State<ActiveNavigationScreen> createState() => _ActiveNavigationScreenState();
}

class _ActiveNavigationScreenState extends State<ActiveNavigationScreen> {
  final _destination = TextEditingController();
  final _speech = stt.SpeechToText();
  final _tts = TrTtsService();
  bool _listening = false;
  bool _busy = false;
  String _status = 'Hedefinizi yazın veya sesli girin.';

  void _report(String message) {
    if (!mounted) return;
    setState(() => _status = message);
  }

  Future<void> _listen() async {
    if (_busy) return;
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    setState(() => _busy = true);
    try {
      final ready = await _speech.initialize(
        onStatus: (status) {
          if (mounted && (status == 'done' || status == 'notListening')) {
            setState(() => _listening = false);
          }
        },
        onError: (_) {
          if (mounted) setState(() => _listening = false);
          _report('Ses tanıma kullanılamadı. Hedefi yazabilirsiniz.');
        },
      );
      if (!mounted) return;
      if (!ready) {
        _report('Ses tanıma kullanılamadı. Hedefi yazabilirsiniz.');
        return;
      }
      setState(() => _listening = true);
      await _speech.listen(
        localeId: 'tr_TR',
        onResult: (result) {
          if (!mounted) return;
          _destination.text = result.recognizedWords;
          if (result.finalResult) {
            setState(() => _listening = false);
            _report('Hedefi kontrol edip haritayı açın.');
          }
        },
      );
    } catch (_) {
      if (mounted) setState(() => _listening = false);
      _report('Ses tanıma başlatılamadı.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openMaps() async {
    final destination = _destination.text.trim();
    if (destination.isEmpty || _busy) return;
    setState(() => _busy = true);
    try {
      await _speech.stop();
      final opened = await launchUrl(walkingDirections(destination),
          mode: LaunchMode.externalApplication);
      _report(opened ? 'Harita açıldı.' : 'Harita açılamadı.');
    } catch (_) {
      _report('Harita açılamadı.');
    } finally {
      if (mounted) setState(() { _busy = false; _listening = false; });
    }
  }

  Future<void> _location() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _report('Konum servisi kapalı.');
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        _report('Konum izni verilmedi.');
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        timeLimit: const Duration(seconds: 15),
      );
      _report('Konum alındı. Tahmini GPS doğruluğu: ${position.accuracy.round()} m.');
    } catch (_) {
      _report('Konum alınamadı. Haritayı yine de açabilirsiniz.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _speech.cancel();
    _tts.stop();
    _destination.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Sesli Navigasyon')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Yaya rotası harita uygulamasında açılır. Erişilebilir rota garantisi verilmez.'),
          const SizedBox(height: 16),
          TextField(
            controller: _destination,
            decoration: const InputDecoration(labelText: 'Hedef'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy ? null : _listen,
            icon: Icon(_listening ? Icons.mic_off : Icons.mic),
            label: Text(_listening ? 'Dinlemeyi durdur' : 'Sesli hedef gir'),
          ),
          FilledButton.icon(
            onPressed: _busy ? null : _openMaps,
            icon: const Icon(Icons.directions_walk),
            label: const Text('Haritada rotayı aç'),
          ),
          OutlinedButton(onPressed: _busy ? null : _location, child: const Text('Konumu kontrol et')),
          const SizedBox(height: 16),
          Semantics(liveRegion: true, child: Text(_status)),
          TextButton(onPressed: () => _tts.speak(_status), child: const Text('Durumu sesli oku')),
        ],
      ),
    ),
  );
}
