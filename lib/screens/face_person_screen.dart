import 'package:flutter/material.dart';
import 'camera_assistant_screen.dart';

class FacePersonScreen extends StatelessWidget {
  const FacePersonScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const CameraAssistantScreen(mode: CameraAssistantMode.faces);
}
