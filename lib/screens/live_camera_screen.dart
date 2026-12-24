import 'package:flutter/material.dart';
import 'camera_assistant_screen.dart';

class LiveCameraScreen extends StatelessWidget {
  const LiveCameraScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const CameraAssistantScreen(mode: CameraAssistantMode.objects);
}
