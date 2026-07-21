import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart'; // YENİ: İzin yöneticisi
import 'dart:async';
import 'dart:convert';
import '../services/feature_permission_service.dart';
import '../services/tr_tts_service.dart';

class SmartBuildingScreen extends StatefulWidget {
  const SmartBuildingScreen({Key? key}) : super(key: key);

  @override
  State<SmartBuildingScreen> createState() => _SmartBuildingScreenState();
}

class _SmartBuildingScreenState extends State<SmartBuildingScreen> {
  final TrTtsService _ttsService = TrTtsService();
  final FeaturePermissionService _permissionService = FeaturePermissionService();
  final String targetDeviceName = "ASANSOR_ESP32"; 
  
  bool _isScanning = false;
  bool _isNearElevator = false;
  bool _hasCalledElevator = false;
  bool _permissionsDeniedPermanently = false;
  BluetoothDevice? _targetDevice;
  
  Timer? _proximityTimer;
  StreamSubscription<List<ScanResult>>? _scanSubscription;
  int _secondsWaited = 0;
  String _statusText = "Asansör aranıyor...";

  @override
  void initState() {
    super.initState();
    _initTTSAndBluetooth();
  }

  Future<void> _initTTSAndBluetooth() async {
    await _ttsService.init();
    await _ttsService.speak("Akıllı bina moduna geçildi.");
    
    // YENİ: Tarama başlamadan önce kullanıcıdan resmi olarak izin istiyoruz
    await _requestPermissionsAndStart();
  }

  // YENİ: Android 12+ Güvenlik İzinleri Kontrolü
  Future<void> _requestPermissionsAndStart() async {
    final PermissionFlowResult result =
        await _permissionService.ensureBluetoothAndLocationPermissions();

    if (result.granted) {
      if (mounted) {
        setState(() => _permissionsDeniedPermanently = false);
      }
      _startRadar();
    } else {
      setState(() {
        _permissionsDeniedPermanently = result.permanentlyDenied;
        _statusText = result.permanentlyDenied
            ? "İzinler kalıcı reddedildi. Ayarlardan izin verin."
            : "İzinler reddedildi. Sistem çalışamaz.";
      });
      await _ttsService.speak("Bluetooth ve Konum izinleri verilmediği için asansör aranamıyor.");
    }
  }

  void _startRadar() async {
    try {
      if (await FlutterBluePlus.adapterState.first == BluetoothAdapterState.on) {
        setState(() {
          _isScanning = true;
          _statusText = "Asansör aranıyor...";
        });
        
        await _ttsService.speak("Radar aktif, asansör aranıyor.");
        await FlutterBluePlus.startScan(timeout: const Duration(days: 1));

        _scanSubscription?.cancel();
        _scanSubscription = FlutterBluePlus.scanResults.listen((results) {
          if (_hasCalledElevator) return; 

          bool foundElevatorNearby = false;

          for (ScanResult r in results) {
            if (r.device.platformName == targetDeviceName || r.advertisementData.advName == targetDeviceName) {
              if (r.rssi > -70) {
                foundElevatorNearby = true;
                _targetDevice = r.device;
                if (!_isNearElevator) _startProximityTimer();
                break;
              }
            }
          }

          if (!foundElevatorNearby && _isNearElevator) {
            _cancelProximityTimer();
          }
        });
      } else {
        setState(() => _statusText = "Lütfen Bluetooth'u açın.");
        _ttsService.speak("Lütfen cihazınızın Bluetooth özelliğini açın.");
      }
    } catch (e) {
      debugPrint("Bluetooth Başlatma Hatası: $e");
    }
  }

  void _startProximityTimer() {
    setState(() {
      _isNearElevator = true;
      _secondsWaited = 0;
      _statusText = "Asansör algılandı. Bekleniyor...";
    });

    _ttsService.speak("Asansör alanındasınız. Lütfen bekleyin.");

    _proximityTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _secondsWaited++);
      if (_secondsWaited >= 4) {
        _callElevator();
      }
    });
  }

  void _cancelProximityTimer() {
    _proximityTimer?.cancel();
    setState(() {
      _isNearElevator = false;
      _secondsWaited = 0;
      _statusText = "Uzaklaşıldı. Asansör aranıyor...";
    });
  }

  void _callElevator() async {
    _proximityTimer?.cancel();
    final bool commandSent = await _sendElevatorCommand();
    if (!commandSent) {
      setState(() {
        _hasCalledElevator = false;
        _statusText = "Asansöre komut gönderilemedi. Tekrar yaklaşın.";
      });
      await _ttsService.speak("Asansöre komut gönderilemedi. Lütfen tekrar deneyin.");
      return;
    }

    setState(() {
      _hasCalledElevator = true;
      _isScanning = false;
      _statusText = "ASANSÖR ÇAĞRILDI!";
    });

    await FlutterBluePlus.stopScan();
    await _ttsService.speak("Asansör çağrıldı. Lütfen kapının açılmasını bekleyin.");
    
    Future.delayed(const Duration(seconds: 30), () {
      if (mounted) {
        setState(() {
          _hasCalledElevator = false;
          _isNearElevator = false;
          _statusText = "Asansör aranıyor...";
        });
        _startRadar();
      }
    });
  }

  Future<bool> _sendElevatorCommand() async {
    final BluetoothDevice? device = _targetDevice;
    if (device == null) return false;

    try {
      await device.connect(
        timeout: const Duration(seconds: 8),
        license: License.free,
      );
    } catch (_) {
      // Cihaz zaten bağlı olabilir.
    }

    try {
      final List<BluetoothService> services = await device.discoverServices();
      for (final BluetoothService service in services) {
        for (final BluetoothCharacteristic characteristic in service.characteristics) {
          if (!characteristic.properties.write && !characteristic.properties.writeWithoutResponse) {
            continue;
          }
          final bool withoutResponse = characteristic.properties.writeWithoutResponse;
          await characteristic.write(utf8.encode("CALL_ELEVATOR"), withoutResponse: withoutResponse);
          return true;
        }
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  void _simulateApproachingElevator() {
    if (!_isNearElevator && !_hasCalledElevator) {
      _startProximityTimer();
    } else {
      _cancelProximityTimer();
    }
  }

  @override
  void dispose() {
    _proximityTimer?.cancel();
    _scanSubscription?.cancel();
    FlutterBluePlus.stopScan();
    _ttsService.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // YENİ: Görme engelli ekran okuyucusunun (TalkBack) okuyacağı gizli metni duruma göre belirliyoruz
    String semanticLabel = _hasCalledElevator 
        ? "Asansör başarıyla çağrıldı. Kapının açılmasını bekleyin."
        : (_isNearElevator 
            ? "Asansör alanındasınız. Sistem asansörü çağırmak için geçip gitmediğinizi doğruluyor. $_secondsWaited saniye geçti."
            : "Radar aktif. Yakınınızda asansör aranıyor.");

    return Scaffold(
      appBar: AppBar(
        title: const Text('Akıllı Bina / Asansör', style: TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF1F2937),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      backgroundColor: const Color(0xFF111827),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // YENİ: Semantics widget'ı ile görseli körler için "sesli bir nesneye" dönüştürdük
            Semantics(
              label: semanticLabel,
              liveRegion: true, // Durum değiştikçe ekran okuyucunun otomatik okumasını sağlar
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 500),
                width: _hasCalledElevator ? 200 : (_isNearElevator ? 180 : 150),
                height: _hasCalledElevator ? 200 : (_isNearElevator ? 180 : 150),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _hasCalledElevator 
                      ? Colors.greenAccent.withOpacity(0.3) 
                      : (_isNearElevator ? Colors.orangeAccent.withOpacity(0.3) : Colors.blueAccent.withOpacity(0.2)),
                  border: Border.all(
                    color: _hasCalledElevator 
                        ? Colors.greenAccent 
                        : (_isNearElevator ? Colors.orangeAccent : Colors.blueAccent),
                    width: 4,
                  ),
                ),
                child: Icon(
                  _hasCalledElevator ? Icons.elevator : Icons.radar,
                  size: 80,
                  color: _hasCalledElevator ? Colors.greenAccent : Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 40),
            
            Text(
              _statusText,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 24, 
                fontWeight: FontWeight.bold,
                color: _hasCalledElevator ? Colors.greenAccent : Colors.white,
              ),
            ),
            
            if (_isNearElevator && !_hasCalledElevator) ...[
              const SizedBox(height: 20),
              Text(
                "Bekleme Süresi: $_secondsWaited / 4",
                style: const TextStyle(fontSize: 20, color: Colors.orangeAccent),
              ),
              const SizedBox(height: 10),
              const Text(
                "(Geçip gitmediğinizi doğrulamak için bekleniyor)",
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
            ],

            const SizedBox(height: 80),

            // Simülasyon Butonu
            Semantics(
              button: true,
              hint: "ESP32 olmadan asansöre yaklaşma durumunu test etmek için çift dokunun",
              child: ElevatedButton.icon(
                onPressed: _simulateApproachingElevator,
                icon: Icon(_isNearElevator ? Icons.directions_walk : Icons.sensor_door, color: Colors.black),
                label: Text(_isNearElevator ? "Asansörden Uzaklaş" : "Asansöre Yaklaş (Test)"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                ),
              ),
            ),
            if (_permissionsDeniedPermanently) ...[
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: openAppSettings,
                child: const Text("Uygulama Ayarlarını Aç"),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
