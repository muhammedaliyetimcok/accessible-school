import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_object_detection/google_mlkit_object_detection.dart';
import '../main.dart'; 
import '../services/camera_bootstrap_service.dart';
import '../services/feature_permission_service.dart';
import '../services/tr_tts_service.dart';

class LiveCameraScreen extends StatefulWidget {
  const LiveCameraScreen({Key? key}) : super(key: key);
  @override
  State<LiveCameraScreen> createState() => _LiveCameraScreenState();
}

class _LiveCameraScreenState extends State<LiveCameraScreen> {
  CameraController? _controller;
  final TrTtsService _ttsService = TrTtsService();
  final CameraBootstrapService _cameraBootstrapService = CameraBootstrapService();
  final FeaturePermissionService _permissionService = FeaturePermissionService();
  
  final ObjectDetector _objectDetector = ObjectDetector(
    options: ObjectDetectorOptions(
      mode: DetectionMode.single,
      classifyObjects: true,
      multipleObjects: true,
    ),
  );
  
  bool _isCameraReady = false;
  bool _isScanning = false;
  bool _isCooldown = false; 
  String _statusText = "Ekrana dokunarak önünüzü tarayın.";
  bool _obstacleFound = false;
  String? _cameraErrorText;

  // YENİ: Sözlük devasa şekilde genişletildi. Şişe, bardak, kapı kolu her şey eklendi.
  final Map<String, String> _trDictionary = {
    "desk": "Masa", "table": "Masa", "chair": "Sandalye",
    "person": "Insan", "man": "Adam", "woman": "Kadin", "boy": "Cocuk", "girl": "Cocuk",
    "car": "Araba", "vehicle": "Arac", "door": "Kapi", 
    "cabinet": "Dolap", "couch": "Koltuk", "sofa": "Koltuk", "furniture": "Mobilya",
    "bed": "Yatak", "television": "Televizyon", "monitor": "Ekran",
    "computer": "Bilgisayar", "laptop": "Bilgisayar", "keyboard": "Klavye",
    "bicycle": "Bisiklet", "motorcycle": "Motosiklet", "bus": "Otobus",
    "cat": "Kedi", "dog": "Kopek", "stairs": "Merdiven", "tree": "Agac",
    "bottle": "Sise", "water bottle": "Su Sisesi", "cup": "Bardak", "mug": "Kupa",
    "bag": "Canta", "backpack": "Sirt Cantasi", "shoe": "Ayakkabi",
    "phone": "Telefon", "mobile phone": "Cep Telefonu", "book": "Kitap"
  };

  final List<String> _ignoreEnvironment = [
    "room", "floor", "ceiling", "building", "house", "sky", "road", "street", "window", "wall"
  ];

  double _estimateDistanceMeters({
    required double normalizedArea,
    required double normalizedBottom,
  }) {
    // Heuristic distance approximation (single camera):
    // larger area + lower (towards bottom) means closer object.
    final double distance =
        2.8 - (normalizedArea * 12.0) - ((normalizedBottom - 0.5) * 1.1);
    return distance.clamp(0.4, 4.0);
  }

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
        _cameraErrorText = "Kamera bulunamadı. Lütfen cihazınızı kontrol edin.";
      });
      await _ttsService.speak("Kamera bulunamadı.");
      return;
    }

    try {
      _controller = await _cameraBootstrapService.createController(
        cameras: cameras,
        resolution: ResolutionPreset.medium,
      );
      if (_controller == null) {
        setState(() {
          _cameraErrorText = "Kamera başlatılamadı. Lütfen tekrar deneyin.";
        });
        await _ttsService.speak("Kamera başlatılamadı.");
        return;
      }
      if (!mounted) return;
      
      double minZoom = await _controller!.getMinZoomLevel();
      await _controller!.setZoomLevel(minZoom);

      setState(() => _isCameraReady = true);
      await _ttsService.speak("Kamera açıldı. Çevreyi taramak için ekrana dokunun.");
    } catch (e) {
      setState(() {
        _cameraErrorText = "Kamera başlatılamadı. İzin verip tekrar deneyin.";
      });
      await _ttsService.speak("Kamera başlatılamadı. Lütfen izinleri kontrol edin.");
      debugPrint("Kamera hatası: $e");
    }
  }

  Future<void> _scanRealEnvironmentOnTap() async {
    if (!_isCameraReady || _isScanning || _isCooldown) return;

    setState(() { 
      _isScanning = true; 
      _isCooldown = true; 
      _statusText = "Önünüz kontrol ediliyor..."; 
      _obstacleFound = false; 
    });
    
    await _ttsService.speak("Kontrol ediliyor");

    try {
      XFile file = await _controller!.takePicture();
      final bytes = await file.readAsBytes();
      final decodedImage = await decodeImageFromList(bytes);
      final inputImage = InputImage.fromFilePath(file.path);
      final List<DetectedObject> objects = await _objectDetector.processImage(inputImage);

      String? detectedObstacle;
      double? detectedDistance;
      double highestScore = 0.0;
      final double imageWidth = decodedImage.width.toDouble();
      final double imageHeight = decodedImage.height.toDouble();

      // Orta-alttaki "yurume alani" (normalized)
      const double roiLeft = 0.25;
      const double roiTop = 0.35;
      const double roiRight = 0.75;
      const double roiBottom = 0.90;
      const double coreLeft = 0.38;
      const double coreRight = 0.62;

      for (final DetectedObject object in objects) {
        final Rect b = object.boundingBox;
        final double left = (b.left / imageWidth).clamp(0.0, 1.0);
        final double top = (b.top / imageHeight).clamp(0.0, 1.0);
        final double right = (b.right / imageWidth).clamp(0.0, 1.0);
        final double bottom = (b.bottom / imageHeight).clamp(0.0, 1.0);

        final double ix = (right < roiRight ? right : roiRight) - (left > roiLeft ? left : roiLeft);
        final double iy = (bottom < roiBottom ? bottom : roiBottom) - (top > roiTop ? top : roiTop);
        final double intersection = (ix > 0 && iy > 0) ? ix * iy : 0.0;
        final double area = ((right - left) * (bottom - top)).clamp(0.0, 1.0);
        final double overlapRatio = area > 0 ? (intersection / area) : 0.0;
        final double centerX = (left + right) / 2.0;

        // Nesnenin cogu yurume alaninda degilse uyari verme
        if (overlapRatio < 0.35) continue;

        final double distanceMeters = _estimateDistanceMeters(
          normalizedArea: area,
          normalizedBottom: bottom,
        );

        // Uzak nesneleri es gec.
        if (distanceMeters > 2.4) continue;
        // Orta koridorda degilse ve cok yakin da degilse, kullanici kacabilir.
        final bool inCoreLane = centerX >= coreLeft && centerX <= coreRight;
        if (!inCoreLane && distanceMeters > 1.2) continue;

        String labelText = "engel";
        double confidence = 0.65;
        if (object.labels.isNotEmpty) {
          object.labels.sort((a, b) => b.confidence.compareTo(a.confidence));
          labelText = object.labels.first.text.toLowerCase();
          confidence = object.labels.first.confidence;
        }

        if (_ignoreEnvironment.contains(labelText)) continue;

        final double proximity = (1.0 / distanceMeters).clamp(0.0, 2.5);
        final double score = (confidence * 0.55) + (area * 0.20) + (proximity * 0.25);
        if (score > highestScore) {
          highestScore = score;
          detectedObstacle = _trDictionary[labelText] ?? labelText;
          detectedDistance = distanceMeters;
        }
      }

      if (detectedObstacle != null) {
        final String distanceText = detectedDistance != null
            ? "${detectedDistance!.toStringAsFixed(1)} metre"
            : "yakinda";
        _statusText = "DIKKAT! $distanceText ileride: $detectedObstacle";
        _obstacleFound = true;
      } else {
        _statusText = "Yol temiz, yakınınızda engel yok.";
        _obstacleFound = false;
      }
    } catch (e) {
      _statusText = "Tarama hatası oluştu.";
    }

    setState(() => _isScanning = false);
    await _ttsService.speak(_statusText);

    await Future.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _isCooldown = false); 
  }

  @override
  void dispose() {
    _controller?.dispose();
    _objectDetector.close();
    _ttsService.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Canlı Çevre Taraması')),
      backgroundColor: Colors.black,
      body: _cameraErrorText != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.camera_alt_outlined, color: Colors.white, size: 48),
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
              onTap: _scanRealEnvironmentOnTap,
              behavior: HitTestBehavior.opaque,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CameraPreview(_controller!),
                  Center(
                    child: Container(
                      width: 250,
                      height: 400,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.greenAccent.withOpacity(0.4), width: 3),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Center(child: Icon(Icons.touch_app, size: 80, color: Colors.white.withOpacity(0.3))),
                    ),
                  ),
                  if (_isScanning) Container(color: Colors.black54, child: const Center(child: CircularProgressIndicator(color: Colors.greenAccent))),
                  Positioned(
                    bottom: 50, left: 20, right: 20,
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.black87, 
                        borderRadius: BorderRadius.circular(15), 
                        border: Border.all(color: _obstacleFound ? Colors.redAccent : Colors.greenAccent, width: 3)
                      ),
                      child: Text(
                        _statusText,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: _obstacleFound ? Colors.redAccent : Colors.greenAccent, fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            )
          : const Center(child: CircularProgressIndicator(color: Colors.white)),
    );
  }
}
