import 'package:camera/camera.dart';

class CameraBootstrapService {
  Future<CameraController?> createController({
    required List<CameraDescription> cameras,
    required ResolutionPreset resolution,
  }) async {
    if (cameras.isEmpty) {
      return null;
    }
    final CameraController controller = CameraController(
      cameras.first,
      resolution,
      enableAudio: false,
    );
    await controller.initialize();
    return controller;
  }
}
