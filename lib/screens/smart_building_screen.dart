import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/tr_tts_service.dart';

class SmartBuildingScreen extends StatefulWidget {
  const SmartBuildingScreen({super.key});

  @override
  State<SmartBuildingScreen> createState() => _SmartBuildingScreenState();
}

class _SmartBuildingScreenState extends State<SmartBuildingScreen> {
  final _tts = TrTtsService();
  StreamSubscription<List<ScanResult>>? _subscription;
  bool _scanning = false;
  bool _starting = false;
  bool _found = false;
  String _status = 'Taramayı başlatın veya demoyu deneyin.';

  void _report(String message) {
    if (!mounted) return;
    setState(() => _status = message);
  }

  Future<void> _scan() async {
    if (_scanning || _starting) return;
    setState(() { _starting = true; _found = false; });
    try {
      final statuses = await [
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
        Permission.locationWhenInUse,
      ].request();
      if (!mounted) return;
      if (statuses.values.any((status) => status.isPermanentlyDenied)) {
        _report('Bluetooth izinlerini ayarlardan kontrol edin.');
        return;
      }
      final adapter = await FlutterBluePlus.adapterState.first.timeout(const Duration(seconds: 5));
      if (!mounted) return;
      if (adapter != BluetoothAdapterState.on) {
        _report('Bluetooth kapalı veya kullanılamıyor.');
        return;
      }
      setState(() { _scanning = true; _status = 'ASANSOR_ESP32 aranıyor…'; });
      _subscription = FlutterBluePlus.onScanResults.listen((results) {
        if (!mounted || !_scanning) return;
        final found = results.any((r) =>
            r.advertisementData.advName == 'ASANSOR_ESP32' ||
            r.device.platformName == 'ASANSOR_ESP32');
        if (found && !_found) {
          _found = true;
          _report('Demo cihaz adı algılandı. Kimliği ve asansör durumu doğrulanmadı.');
        }
      });
      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 10));
      await FlutterBluePlus.isScanning.where((value) => !value).first.timeout(const Duration(seconds: 15));
      if (!_found) _report('Demo cihaz bulunamadı.');
    } catch (_) {
      _report('Bluetooth taraması tamamlanamadı.');
    } finally {
      await _subscription?.cancel();
      _subscription = null;
      try { await FlutterBluePlus.stopScan(); } catch (_) {}
      if (mounted) setState(() { _starting = false; _scanning = false; });
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    FlutterBluePlus.stopScan().catchError((Object _) {});
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Akıllı Bina Entegrasyonu')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Icon(Icons.radar, size: 72),
          const SizedBox(height: 16),
          const Text('BLE keşif prototipi. Gerçek asansöre komut göndermez.'),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _starting || _scanning ? null : _scan,
            child: Text(_scanning ? 'Taranıyor…' : 'BLE cihazı ara'),
          ),
          OutlinedButton(
            onPressed: _starting || _scanning ? null : () {
              _report('Simülasyon: demo çağrı isteği oluşturuldu. Donanıma komut gönderilmedi.');
            },
            child: const Text('Donanımsız demo'),
          ),
          TextButton(onPressed: openAppSettings, child: const Text('İzin ayarları')),
          Semantics(liveRegion: true, child: Text(_status)),
          TextButton(onPressed: () => _tts.speak(_status), child: const Text('Durumu sesli oku')),
        ],
      ),
    ),
  );
}
