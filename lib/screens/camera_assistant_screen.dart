import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:google_mlkit_object_detection/google_mlkit_object_detection.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:permission_handler/permission_handler.dart';

import '../services/tr_tts_service.dart';

enum CameraAssistantMode { text, objects, faces }

class CameraAssistantScreen extends StatefulWidget {
  const CameraAssistantScreen({super.key, required this.mode});
  final CameraAssistantMode mode;

  @override
  State<CameraAssistantScreen> createState() => _CameraAssistantScreenState();
}

class _CameraAssistantScreenState extends State<CameraAssistantScreen>
    with WidgetsBindingObserver {
  final _tts = TrTtsService();
  CameraController? _camera;
  bool _loading = false;
  bool _scanning = false;
  bool _foreground = true;
  int _generation = 0;
  String _status = 'Kamera hazırlanıyor.';
  String? _error;

  String get _title => switch (widget.mode) {
    CameraAssistantMode.text => 'Metin Okuyucu (OCR)',
    CameraAssistantMode.objects => 'Engel ve Tehlike Algılama',
    CameraAssistantMode.faces => 'Yüz ve Kişi Algılama',
  };

  String get _guidance => switch (widget.mode) {
    CameraAssistantMode.text => 'Metni kadraja alın ve tara düğmesine basın.',
    CameraAssistantMode.objects =>
      'Tek karede nesne algılanır. Mesafe veya güvenli geçiş doğrulanamaz.',
    CameraAssistantMode.faces => 'Görüntüdeki yüzler sayılır. Kimlik belirlenmez.',
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initialize();
  }

  bool _valid(int generation) =>
      mounted && _foreground && generation == _generation;

  Future<void> _initialize() async {
    if (!mounted || _loading || !_foreground || _scanning) return;
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    CameraController? next;
    try {
      final permission = await Permission.camera.request();
      if (!_valid(generation)) return;
      if (!permission.isGranted) {
        setState(() => _error = 'Kamera izni verilmedi.');
        return;
      }
      final cameras = await availableCameras();
      if (!_valid(generation)) return;
      if (cameras.isEmpty) {
        setState(() => _error = 'Bu cihazda kamera bulunamadı.');
        return;
      }
      final selected = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      next = CameraController(selected, ResolutionPreset.high, enableAudio: false);
      await next.initialize();
      if (!_valid(generation)) return;
      setState(() {
        _camera = next;
        _status = _guidance;
      });
      next = null;
    } catch (_) {
      if (_valid(generation)) {
        setState(() => _error = 'Kamera başlatılamadı. Tekrar deneyin.');
      }
    } finally {
      await next?.dispose();
      if (mounted) {
        setState(() => _loading = false);
        if (_foreground && generation != _generation) _initialize();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _foreground = true;
      if (_camera == null) _initialize();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _foreground = false;
      ++_generation;
      final camera = _camera;
      if (mounted) setState(() => _camera = null);
      camera?.dispose();
      _tts.stop();
    }
  }

  Future<String> _analyze(String path) async {
    final input = InputImage.fromFilePath(path);
    switch (widget.mode) {
      case CameraAssistantMode.text:
        final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
        try {
          final result = await recognizer.processImage(input);
          final text = result.text.trim();
          return text.isEmpty ? 'Metin algılanamadı. Tekrar deneyin.' : text;
        } finally {
          await recognizer.close();
        }
      case CameraAssistantMode.objects:
        final detector = ObjectDetector(
          options: ObjectDetectorOptions(
            mode: DetectionMode.single,
            classifyObjects: true,
            multipleObjects: true,
          ),
        );
        try {
          final objects = await detector.processImage(input);
          if (objects.isEmpty) {
            return 'Nesne algılanamadı. Bu sonuç yolun güvenli olduğunu göstermez.';
          }
          return '${objects.length} nesne algılandı. Mesafe doğrulanamadı.';
        } finally {
          await detector.close();
        }
      case CameraAssistantMode.faces:
        final detector = FaceDetector(
          options: FaceDetectorOptions(performanceMode: FaceDetectorMode.accurate),
        );
        try {
          final faces = await detector.processImage(input);
          return faces.isEmpty
              ? 'Yüz algılanamadı.'
              : '${faces.length} yüz algılandı. Kimlik belirlenmedi.';
        } finally {
          await detector.close();
        }
    }
  }

  Future<void> _scan() async {
    final camera = _camera;
    if (_scanning || _loading || camera == null || !_foreground) return;
    final generation = _generation;
    XFile? photo;
    setState(() {
      _scanning = true;
      _status = 'Taranıyor…';
    });
    try {
      photo = await camera.takePicture();
      if (!_valid(generation)) return;
      final result = await _analyze(photo.path);
      if (!_valid(generation)) return;
      setState(() => _status = result);
      await _tts.speak(result);
    } catch (_) {
      if (_valid(generation)) {
        setState(() => _status = 'Tarama tamamlanamadı. Tekrar deneyin.');
        await _tts.speak(_status);
      }
    } finally {
      if (photo != null) {
        try {
          await File(photo.path).delete();
        } catch (_) {}
      }
      if (mounted) {
        setState(() => _scanning = false);
        if (_foreground && _camera == null) _initialize();
      }
    }
  }

  @override
  void dispose() {
    ++_generation;
    WidgetsBinding.instance.removeObserver(this);
    _camera?.dispose();
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final camera = _camera;
    return Scaffold(
      appBar: AppBar(title: Text(_title)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(_guidance),
            const SizedBox(height: 16),
            if (camera != null && camera.value.isInitialized)
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: AspectRatio(
                  aspectRatio: 3 / 4,
                  child: Center(child: CameraPreview(camera)),
                ),
              )
            else if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_error != null) ...[
              Text(_error!),
              OutlinedButton(onPressed: _initialize, child: const Text('Tekrar dene')),
              TextButton(onPressed: openAppSettings, child: const Text('İzin ayarları')),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: camera == null || _scanning ? null : _scan,
              icon: const Icon(Icons.document_scanner_outlined),
              label: Text(_scanning ? 'Taranıyor…' : 'Tara ve sesli oku'),
            ),
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: SelectableText(_status, style: Theme.of(context).textTheme.titleMedium),
            ),
            TextButton.icon(
              onPressed: _tts.stop,
              icon: const Icon(Icons.stop),
              label: const Text('Sesi durdur'),
            ),
          ],
        ),
      ),
    );
  }
}
