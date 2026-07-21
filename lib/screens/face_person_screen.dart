import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';
import 'package:image/image.dart' as img;
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../features/vision/face_identity_service.dart';
import '../features/vision/face_person_result_builder.dart';
import '../main.dart';
import '../services/camera_bootstrap_service.dart';
import '../services/feature_permission_service.dart';
import '../services/tr_tts_service.dart';

class FacePersonScreen extends StatefulWidget {
  const FacePersonScreen({super.key});

  @override
  State<FacePersonScreen> createState() => _FacePersonScreenState();
}

class _FacePersonScreenState extends State<FacePersonScreen> {
  CameraController? _controller;
  final TrTtsService _ttsService = TrTtsService();
  final CameraBootstrapService _cameraBootstrapService = CameraBootstrapService();
  final FeaturePermissionService _permissionService = FeaturePermissionService();
  final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      performanceMode: FaceDetectorMode.accurate,
      enableLandmarks: false,
      enableContours: false,
    ),
  );
  final ImageLabeler _imageLabeler = ImageLabeler(
    options: ImageLabelerOptions(confidenceThreshold: 0.75),
  );
  final FaceIdentityService _faceIdentityService = FaceIdentityService();
  final stt.SpeechToText _speech = stt.SpeechToText();

  bool _isCameraReady = false;
  bool _isScanning = false;
  bool _isCooldown = false;
  String _statusText = "Ekrana dokunarak yuz ve kisi taramasi yapin.";
  String? _cameraErrorText;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    await _ttsService.init();

    final bool granted = await _permissionService.ensureCameraPermission();
    if (!granted) {
      setState(() {
        _cameraErrorText = "Kamera izni verilmedi. Ayarlardan izin verin.";
      });
      await _ttsService.speak("Kamera izni verilmedi.");
      return;
    }

    if (cameras.isEmpty) {
      setState(() {
        _cameraErrorText = "Kamera bulunamadi. Lutfen cihazi kontrol edin.";
      });
      await _ttsService.speak("Kamera bulunamadi.");
      return;
    }

    try {
      _controller = await _cameraBootstrapService.createController(
        cameras: cameras,
        resolution: ResolutionPreset.high,
      );
      if (_controller == null) {
        setState(() {
          _cameraErrorText = "Kamera baslatilamadi. Izinleri kontrol edin.";
        });
        await _ttsService.speak("Kamera baslatilamadi.");
        return;
      }
      if (!mounted) return;
      setState(() => _isCameraReady = true);
      await _ttsService.speak("Yuz ve kisi tanima acildi. Taramak icin ekrana dokunun.");
    } catch (_) {
      setState(() {
        _cameraErrorText = "Kamera baslatilamadi. Izinleri kontrol edin.";
      });
      await _ttsService.speak("Kamera baslatilamadi.");
    }
  }

  Future<void> _scanFaceAndPersonOnTap() async {
    if (!_isCameraReady || _isScanning || _isCooldown) return;

    setState(() {
      _isScanning = true;
      _isCooldown = true;
      _statusText = "Yuz ve kisi taraniyor...";
    });

    await _ttsService.speak("Taraniyor");

    try {
      final XFile file = await _controller!.takePicture();
      final InputImage inputImage = InputImage.fromFilePath(file.path);
      final img.Image? decoded = img.decodeImage(await file.readAsBytes());

      final List<Face> faces = await _faceDetector.processImage(inputImage);
      final List<ImageLabel> labels = await _imageLabeler.processImage(inputImage);

      bool personDetected = false;
      double personConfidence = 0.0;
      for (final ImageLabel label in labels) {
        if (label.label.toLowerCase() == "person" && label.confidence > personConfidence) {
          personDetected = true;
          personConfidence = label.confidence;
        }
      }

      String? identifiedName;
      if (faces.isNotEmpty && decoded != null) {
        faces.sort((a, b) => b.boundingBox.width.compareTo(a.boundingBox.width));
        final descriptor = _faceIdentityService.buildDescriptor(
          image: decoded,
          face: faces.first,
        );
        if (descriptor != null) {
          final profiles = await _faceIdentityService.loadProfiles();
          identifiedName = _faceIdentityService.identify(
            queryDescriptor: descriptor,
            profiles: profiles,
          );
        }
      }

      if (identifiedName != null) {
        _statusText = "Karsinizdaki kisi: $identifiedName";
      } else {
        _statusText = buildFacePersonStatus(
          faceCount: faces.length,
          personDetected: personDetected,
        );
      }
    } catch (_) {
      _statusText = "Tarama sirasinda hata olustu.";
    }

    if (!mounted) return;
    setState(() => _isScanning = false);
    await _ttsService.speak(_statusText);

    await Future.delayed(const Duration(seconds: 2));
    if (mounted) {
      setState(() => _isCooldown = false);
    }
  }

  Future<void> _registerFace() async {
    if (!_isCameraReady || _isScanning) return;

    final bool micGranted = await _permissionService.ensureMicrophonePermission();
    if (!micGranted) {
      setState(() => _statusText = "Mikrofon izni verilmedi.");
      await _ttsService.speak("Mikrofon izni verilmedi. Lutfen ayarlardan izin verin.");
      return;
    }

    final String? name = await _listenNameWithVoice(maxAttempts: 2);
    if (name == null || name.isEmpty) {
      setState(() => _statusText = "Isim anlasilmadi. Tekrar deneyin.");
      await _ttsService.speak(
        "Isim iki denemede de anlasilmadi. Lutfen kisi kaydet butonuna tekrar basin.",
      );
      return;
    }

    setState(() {
      _isScanning = true;
      _statusText = "Yuz kaydi aliniyor...";
    });
    await _ttsService.speak("Yuz kaydi aliniyor");

    try {
      final XFile file = await _controller!.takePicture();
      final InputImage inputImage = InputImage.fromFilePath(file.path);
      final img.Image? decoded = img.decodeImage(await file.readAsBytes());
      if (decoded == null) {
        _statusText = "Goruntu islenemedi.";
      } else {
        final List<Face> faces = await _faceDetector.processImage(inputImage);
        if (faces.isEmpty) {
          _statusText = "Yuz bulunamadi. Lutfen tekrar deneyin.";
        } else {
          faces.sort((a, b) => b.boundingBox.width.compareTo(a.boundingBox.width));
          final descriptor = _faceIdentityService.buildDescriptor(
            image: decoded,
            face: faces.first,
          );
          if (descriptor == null) {
            _statusText = "Yuz kaydi alinamadi. Kamerayi daha net tutun.";
          } else {
            await _faceIdentityService.saveProfile(
              FaceProfile(name: name, descriptor: descriptor),
            );
            _statusText = "$name kaydedildi.";
          }
        }
      }
    } catch (_) {
      _statusText = "Kayit sirasinda hata olustu.";
    }

    if (!mounted) return;
    setState(() => _isScanning = false);
    await _ttsService.speak(_statusText);
  }

  Future<String?> _listenNameWithVoice({int maxAttempts = 2}) async {
    final bool available = await _speech.initialize();
    if (!available) {
      await _ttsService.speak("Ses tanima servisi acilamadi.");
      return null;
    }

    for (int attempt = 1; attempt <= maxAttempts; attempt++) {
      if (attempt == 1) {
        await _ttsService.speak(
          "Kayit icin lutfen adinizi soyleyin. Soyledikten sonra bir kac saniye bekleyin.",
        );
      } else {
        await _ttsService.speak(
          "Isim anlasilmadi. Tekrar adinizi soyleyin.",
        );
      }

      String recognized = "";
      await _speech.listen(
        localeId: 'tr_TR',
        onResult: (result) {
          recognized = result.recognizedWords.trim();
        },
        listenFor: const Duration(seconds: 5),
        pauseFor: const Duration(seconds: 2),
      );

      await Future.delayed(const Duration(seconds: 6));
      await _speech.stop();

      final String cleaned =
          recognized.replaceAll(RegExp(r'[^a-zA-ZçğıöşüÇĞİÖŞÜ\s]'), '').trim();
      if (cleaned.isEmpty) {
        continue;
      }

      final bool confirmed = await _askNameConfirmation(cleaned);
      if (confirmed) return cleaned;
    }
    return null;
  }

  Future<bool> _askNameConfirmation(String name) async {
    await _ttsService.speak("$name olarak algilandi. Dogruysa onayla butonuna basin.");
    if (!mounted) return false;
    final bool? approved = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Isim Onayi"),
          content: Text("Algilanan isim: $name"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Tekrar Dene"),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Onayla"),
            ),
          ],
        );
      },
    );
    return approved ?? false;
  }

  @override
  void dispose() {
    _speech.stop();
    _controller?.dispose();
    _faceDetector.close();
    _imageLabeler.close();
    _ttsService.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Yuz ve Kisi Tanima")),
      floatingActionButton: Semantics(
        button: true,
        hint: "Sesli olarak kisi kaydi almak icin cift dokunun",
        child: FloatingActionButton.extended(
          onPressed: _registerFace,
          icon: const Icon(Icons.person_add),
          label: const Text("Kisi Kaydet"),
        ),
      ),
      backgroundColor: Colors.black,
      body: _cameraErrorText != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.face_retouching_natural, color: Colors.white, size: 48),
                    const SizedBox(height: 16),
                    Text(
                      _cameraErrorText!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 18),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        setState(() => _cameraErrorText = null);
                        _initializeCamera();
                      },
                      child: const Text("Tekrar Dene"),
                    ),
                  ],
                ),
              ),
            )
          : _isCameraReady && _controller != null
              ? GestureDetector(
                  onTap: _scanFaceAndPersonOnTap,
                  behavior: HitTestBehavior.opaque,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CameraPreview(_controller!),
                      Center(
                        child: Container(
                          width: 240,
                          height: 320,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.cyanAccent.withOpacity(0.5), width: 3),
                          ),
                          child: Center(
                            child: Icon(Icons.touch_app, size: 72, color: Colors.white.withOpacity(0.35)),
                          ),
                        ),
                      ),
                      if (_isScanning)
                        Container(
                          color: Colors.black54,
                          child: const Center(
                            child: CircularProgressIndicator(color: Colors.cyanAccent),
                          ),
                        ),
                      Positioned(
                        bottom: 40,
                        left: 16,
                        right: 16,
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.black87,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.cyanAccent, width: 2),
                          ),
                          child: Text(
                            _statusText,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.cyanAccent,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
    );
  }
}
