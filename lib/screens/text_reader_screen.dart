import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../main.dart'; // Kameralar listesini almak için main'i import ediyoruz
import '../services/camera_bootstrap_service.dart';
import '../services/feature_permission_service.dart';
import '../services/tr_tts_service.dart';

class TextReaderScreen extends StatefulWidget {
  const TextReaderScreen({Key? key}) : super(key: key);
  @override
  State<TextReaderScreen> createState() => _TextReaderScreenState();
}

class _TextReaderScreenState extends State<TextReaderScreen> {
  CameraController? _controller;
  final TrTtsService _ttsService = TrTtsService();
  final CameraBootstrapService _cameraBootstrapService = CameraBootstrapService();
  final FeaturePermissionService _permissionService = FeaturePermissionService();
  final TextRecognizer _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
  
  bool _isCameraReady = false;
  bool _isScanning = false;
  bool _isCooldown = false; // YENİ: Spam koruması için soğuma değişkeni
  String _statusText = "Ekrana dokunarak metni okutun.";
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
        _cameraErrorText = "Kamera bulunamadı. Lütfen cihazınızı kontrol edin.";
      });
      await _ttsService.speak("Kamera bulunamadı.");
      return;
    }

    try {
      _controller = await _cameraBootstrapService.createController(
        cameras: cameras,
        resolution: ResolutionPreset.high,
      );
      if (_controller == null) {
        setState(() {
          _cameraErrorText = "Kamera başlatılamadı. Lütfen tekrar deneyin.";
        });
        await _ttsService.speak("Kamera başlatılamadı.");
        return;
      }
      if (!mounted) return;
      
      setState(() => _isCameraReady = true);
      await _ttsService.speak("Metin okuyucu açıldı. Lütfen kamerayı yazıya doğru tutup ekrana dokunun.");
    } catch (e) {
      setState(() {
        _cameraErrorText = "Kamera başlatılamadı. İzin verip tekrar deneyin.";
      });
      await _ttsService.speak("Kamera başlatılamadı. Lütfen izinleri kontrol edin.");
      debugPrint("Kamera hatası: $e");
    }
  }

  Future<void> _scanTextOnTap() async {
    // YENİ: Kamera hazır değilse, zaten tarıyorsa veya soğuma süresindeyse (spam) dokunuşları yoksay
    if (!_isCameraReady || _isScanning || _isCooldown) return;

    setState(() { 
      _isScanning = true; 
      _isCooldown = true; // Dokunmayı kilitledik
      _statusText = "Yazılar inceleniyor..."; 
    });
    
    await _ttsService.speak("İnceleniyor");

    try {
      XFile file = await _controller!.takePicture();
      final bytes = await file.readAsBytes();
      final decodedImage = await decodeImageFromList(bytes);
      int imgWidth = decodedImage.width;
      int imgHeight = decodedImage.height;

      final inputImage = InputImage.fromFilePath(file.path);
      final RecognizedText recognizedText = await _textRecognizer.processImage(inputImage);

      if (recognizedText.text.trim().isEmpty) {
        _statusText = "Metin bulunamadı. Lütfen kamerayı bir yazıya doğru tutun.";
        await _ttsService.speak(_statusText);
        setState(() => _isScanning = false);
        
        // Erken çıkışta da kilidi açmayı unutmuyoruz
        await Future.delayed(const Duration(seconds: 2));
        if (mounted) setState(() => _isCooldown = false);
        return;
      }

      // Yalanci "metin sigmiyor" hatasini azaltmak icin:
      // - anlamsiz/kucuk bloklari disla
      // - kenar toleransini biraz daha esnek tut
      final List<TextBlock> meaningfulBlocks = recognizedText.blocks.where((block) {
        final String text = block.text.trim();
        final double blockWidth = block.boundingBox.width.toDouble();
        final double blockHeight = block.boundingBox.height.toDouble();
        final double blockArea = blockWidth * blockHeight;
        final double imageArea = (imgWidth * imgHeight).toDouble();

        if (text.length < 3) return false;
        if (blockArea < imageArea * 0.002) return false;
        return true;
      }).toList();

      final List<TextBlock> blocksForBounds =
          meaningfulBlocks.isNotEmpty ? meaningfulBlocks : recognizedText.blocks;

      double minX = imgWidth.toDouble();
      double minY = imgHeight.toDouble();
      double maxX = 0;
      double maxY = 0;

      for (final TextBlock block in blocksForBounds) {
        if (block.boundingBox.left < minX) minX = block.boundingBox.left;
        if (block.boundingBox.top < minY) minY = block.boundingBox.top;
        if (block.boundingBox.right > maxX) maxX = block.boundingBox.right;
        if (block.boundingBox.bottom > maxY) maxY = block.boundingBox.bottom;
      }

      final double marginX = imgWidth * 0.02;
      final double marginY = imgHeight * 0.03;

      bool cutLeft = minX < marginX;
      bool cutRight = maxX > (imgWidth - marginX);
      bool cutTop = minY < marginY;
      bool cutBottom = maxY > (imgHeight - marginY);

      bool isCutOff = false;
      String errorMsg = "";

      if (cutLeft && cutRight) {
        errorMsg = "Yazı ekrana tam sığmıyor. Lütfen telefonu biraz uzaklaştırın.";
        isCutOff = true;
      } else if (cutTop && cutBottom) {
        errorMsg = "Yazı dikey olarak sığmıyor. Lütfen telefonu biraz uzaklaştırın.";
        isCutOff = true;
      } else if (cutLeft) {
        errorMsg = "Yazının solu kesilmiş. Lütfen telefonu hafifçe sola kaydırın.";
        isCutOff = true;
      } else if (cutRight) {
        errorMsg = "Yazının sağı kesilmiş. Lütfen telefonu hafifçe sağa kaydırın.";
        isCutOff = true;
      } else if (cutTop) {
        errorMsg = "Yazının üstü kesilmiş. Lütfen telefonu hafifçe yukarı kaldırın.";
        isCutOff = true;
      } else if (cutBottom) {
        errorMsg = "Yazının altı kesilmiş. Lütfen telefonu hafifçe aşağı indirin.";
        isCutOff = true;
      }

      if (isCutOff) {
        _statusText = errorMsg;
        await _ttsService.speak(errorMsg);
      } else {
        String scannedText = recognizedText.text.trim();
        if (scannedText.length < 3) {
          _statusText = "Okunan metin çok belirsiz. Lütfen daha net bir yazıya tutun.";
          await _ttsService.speak("Okunan metin çok belirsiz. Lütfen daha net bir yazıya tutun.");
        } else {
          _statusText = "Okunan Metin:\n$scannedText";
          await _ttsService.speak("Okunuyor: $scannedText");
        }
      }
    } catch (e) {
      _statusText = "Okuma hatası oluştu.";
    }

    setState(() => _isScanning = false);

    // YENİ: Tarama bittikten sonra 2 saniye bekle, sonra yeni dokunuş kilidini aç
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _isCooldown = false);
  }

  @override
  void dispose() {
    _controller?.dispose();
    _textRecognizer.close();
    _ttsService.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Metin Okuyucu')),
      backgroundColor: Colors.black,
      body: _cameraErrorText != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.document_scanner_outlined, color: Colors.white, size: 48),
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
              onTap: _scanTextOnTap,
              behavior: HitTestBehavior.opaque,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CameraPreview(_controller!),
                  Center(child: Icon(Icons.document_scanner, size: 100, color: Colors.white.withOpacity(0.3))),
                  if (_isScanning) Container(color: Colors.black54, child: const Center(child: CircularProgressIndicator(color: Colors.blueAccent))),
                  Positioned(
                    bottom: 50, left: 20, right: 20,
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.black87, 
                        borderRadius: BorderRadius.circular(15), 
                        border: Border.all(color: Colors.blueAccent, width: 3)
                      ),
                      child: Text(
                        _statusText,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.blueAccent, fontSize: 18, fontWeight: FontWeight.bold),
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
