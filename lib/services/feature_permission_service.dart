import 'package:permission_handler/permission_handler.dart';

class PermissionFlowResult {
  final bool granted;
  final bool permanentlyDenied;

  const PermissionFlowResult({
    required this.granted,
    required this.permanentlyDenied,
  });
}

class FeaturePermissionService {
  Future<bool> ensureCameraPermission() async {
    final PermissionStatus status = await Permission.camera.request();
    return status.isGranted;
  }

  Future<bool> ensureLocationPermission() async {
    final PermissionStatus status = await Permission.location.request();
    return status.isGranted;
  }

  Future<bool> ensureMicrophonePermission() async {
    final PermissionStatus status = await Permission.microphone.request();
    return status.isGranted;
  }

  Future<PermissionFlowResult> ensureBluetoothAndLocationPermissions() async {
    final Map<Permission, PermissionStatus> statuses = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.location,
    ].request();

    return PermissionFlowResult(
      granted: statuses.values.every((status) => status.isGranted),
      permanentlyDenied: statuses.values.any((status) => status.isPermanentlyDenied),
    );
  }
}
