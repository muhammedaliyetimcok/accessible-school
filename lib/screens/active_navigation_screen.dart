import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:url_launcher/url_launcher.dart';
import '../services/feature_permission_service.dart';
import '../services/tr_tts_service.dart';

class ActiveNavigationScreen extends StatefulWidget {
  const ActiveNavigationScreen({Key? key}) : super(key: key);
  @override
  State<ActiveNavigationScreen> createState() => _ActiveNavigationScreenState();
}

class _ActiveNavigationScreenState extends State<ActiveNavigationScreen> {
  final TrTtsService _ttsService = TrTtsService();
  final FeaturePermissionService _permissionService = FeaturePermissionService();
  final stt.SpeechToText _speech = stt.SpeechToText();
  
  String _currentLocationText = "Konum aranıyor...";
  bool _isLocating = true;
  bool _isListening = false;
  String _spokenDestination = "";

  Future<void> _updateStatusAndSpeak(String message) async {
    if (!mounted) return;
    setState(() {
      _currentLocationText = message;
      _isLocating = false;
    });
    await _ttsService.speak(message);
  }

  @override
  void initState() {
    super.initState();
    _startSequence();
  }

  // YENİ: Seslerin çarpışmasını önleyen sıralı başlatma algoritması
  Future<void> _startSequence() async {
    await _ttsService.init();
    await _ttsService.speak("Navigasyon açıldı. Konumunuz aranıyor.");
    
    // Açılış konuşması bittikten sonra konumu bulmaya başla
    await _getLocationAndAddress();
  }

  Future<void> _getLocationAndAddress() async {
    final bool granted = await _permissionService.ensureLocationPermission();
    if (!granted) {
      await _updateStatusAndSpeak("Konum izni reddedildi. Navigasyon başlatılamıyor.");
      return;
    }

    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      await _updateStatusAndSpeak("GPS kapalı. Lütfen konum servislerini açın.");
      await Geolocator.openLocationSettings();
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        await _updateStatusAndSpeak("Konum izni reddedildi. Navigasyon başlatılamıyor.");
        return;
      }
    }
    if (permission == LocationPermission.deniedForever) {
      await _updateStatusAndSpeak("Konum izni kalıcı olarak reddedildi. Lütfen uygulama ayarlarından izin verin.");
      await Geolocator.openAppSettings();
      return;
    }

    try {
      Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      List<Placemark> placemarks = await placemarkFromCoordinates(position.latitude, position.longitude);
      if (placemarks.isNotEmpty) {
        String address = "${placemarks[0].thoroughfare ?? ''} ${placemarks[0].subLocality ?? ''}";
        setState(() { _currentLocationText = "Buradasınız:\n$address"; _isLocating = false; });
        // Artık diğer ses bittiği için bu ses kesinlikle duyulacak
        await _ttsService.speak("Şu an $address konumundasınız.");
      }
    } catch (e) {
      await _updateStatusAndSpeak("Konum bulunamadı. Lütfen tekrar deneyin.");
    }
  }

  void _listenForDestination() async {
    if (!_isListening) {
      final bool micGranted = await _permissionService.ensureMicrophonePermission();
      if (!micGranted) {
        setState(() {
          _spokenDestination = "Mikrofon izni verilmedi.";
          _isListening = false;
        });
        await _ttsService.speak("Mikrofon izni verilmedi.");
        return;
      }

      bool available = await _speech.initialize();
      if (available) {
        setState(() { _isListening = true; _spokenDestination = "Bekleniyor..."; });
        
        await _ttsService.speak("Nereye gitmek istiyorsunuz?");
        
        setState(() { _spokenDestination = "Sizi dinliyorum..."; });
        _speech.listen(
          localeId: 'tr_TR',
          onResult: (val) {
            setState(() { _spokenDestination = val.recognizedWords; });
            if (val.hasConfidenceRating && val.confidence > 0) {
              _speech.stop();
              _launchRealNavigation(val.recognizedWords);
            }
          },
        );
      } else {
        setState(() {
          _isListening = false;
          _spokenDestination = "Sesli komut başlatılamadı.";
        });
        await _ttsService.speak("Sesli komut servisi kullanılamıyor.");
      }
    } else {
      setState(() => _isListening = false);
      _speech.stop();
    }
  }

  void _launchRealNavigation(String destination) async {
    setState(() => _isListening = false);
    final String query = Uri.encodeComponent(destination);
    final Uri url = Uri.parse("https://www.google.com/maps/dir/?api=1&destination=$query&travelmode=walking&dir_action=navigate");
    try {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (e) {
      await _ttsService.speak("Navigasyon başlatılamadı.");
    }
  }

  @override
  void dispose() {
    _ttsService.stop();
    _speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF111827),
      appBar: AppBar(title: const Text('Navigasyon', style: TextStyle(color: Colors.white)), backgroundColor: const Color(0xFF1F2937), iconTheme: const IconThemeData(color: Colors.white)),
      body: Column(
        children: [
          Expanded(child: Center(child: Text(_currentLocationText, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, color: Colors.yellowAccent)))),
          InkWell(
            onTap: _listenForDestination,
            child: Container(
              height: 300, width: double.infinity, color: _isListening ? Colors.redAccent : Colors.blueAccent,
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(_isListening ? Icons.mic : Icons.mic_none, size: 80, color: Colors.white),
                Text(_isListening ? "DİNLENİYOR..." : "ROTA İÇİN DOKUN", style: const TextStyle(fontSize: 24, color: Colors.white, fontWeight: FontWeight.bold))
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
